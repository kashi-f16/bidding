const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

const db = admin.firestore();

/**
 * Check auctions every minute and close expired ones
 */
exports.checkExpiredAuctions = functions.pubsub
  .schedule('every 1 minutes')
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();
    
    try {
      // Get all active auctions that have ended
      const expiredAuctions = await db
        .collection('auctions')
        .where('status', '==', 'active')
        .where('endTime', '<=', now)
        .get();

      if (expiredAuctions.empty) {
        console.log('No expired auctions found');
        return null;
      }

      console.log(`Found ${expiredAuctions.size} expired auctions`);

      const batch = db.batch();
      const promises = [];

      for (const auctionDoc of expiredAuctions.docs) {
        const auction = auctionDoc.data();
        
        // Update auction status to ended
        batch.update(auctionDoc.ref, { status: 'ended' });

        // If there's a highest bidder, notify winner
        if (auction.highestBidUser) {
          promises.push(
            createNotification({
              userId: auction.highestBidUser,
              type: 'auctionWon',
              title: 'Congratulations! You won!',
              message: `You won the auction for "${auction.title}" with a bid of $${auction.highestBid.toFixed(2)}`,
              auctionId: auctionDoc.id,
              auctionTitle: auction.title,
              amount: auction.highestBid,
            })
          );

          // Notify other bidders they lost
          const bidsSnapshot = await db
            .collection('bids')
            .where('auctionId', '==', auctionDoc.id)
            .get();

          const loserIds = new Set();
          bidsSnapshot.docs.forEach(bidDoc => {
            const bid = bidDoc.data();
            if (bid.userId !== auction.highestBidUser) {
              loserIds.add(bid.userId);
            }
          });

          loserIds.forEach(userId => {
            promises.push(
              createNotification({
                userId: userId,
                type: 'auctionLost',
                title: 'Auction Ended',
                message: `The auction for "${auction.title}" has ended. The winning bid was $${auction.highestBid.toFixed(2)}`,
                auctionId: auctionDoc.id,
                auctionTitle: auction.title,
                amount: auction.highestBid,
              })
            );
          });
        }
      }

      // Commit batch update
      await batch.commit();
      
      // Create all notifications
      await Promise.all(promises);

      console.log(`Successfully processed ${expiredAuctions.size} expired auctions`);
      return null;
    } catch (error) {
      console.error('Error processing expired auctions:', error);
      return null;
    }
  });

/**
 * Notify users when auction is ending in 1 hour
 */
exports.notifyAuctionEnding = functions.pubsub
  .schedule('every 10 minutes')
  .onRun(async (context) => {
    const now = new Date();
    const oneHourLater = new Date(now.getTime() + 60 * 60 * 1000);
    const oneHourTenMinLater = new Date(now.getTime() + 70 * 60 * 1000);

    try {
      // Get auctions ending in the next hour
      const endingAuctions = await db
        .collection('auctions')
        .where('status', '==', 'active')
        .where('endTime', '>', admin.firestore.Timestamp.fromDate(now))
        .where('endTime', '<=', admin.firestore.Timestamp.fromDate(oneHourTenMinLater))
        .get();

      if (endingAuctions.empty) {
        console.log('No auctions ending soon');
        return null;
      }

      console.log(`Found ${endingAuctions.size} auctions ending soon`);

      const promises = [];

      for (const auctionDoc of endingAuctions.docs) {
        const auction = auctionDoc.data();

        // Get all bidders for this auction
        const bidsSnapshot = await db
          .collection('bids')
          .where('auctionId', '==', auctionDoc.id)
          .get();

        const bidderIds = new Set();
        bidsSnapshot.docs.forEach(bidDoc => {
          bidderIds.add(bidDoc.data().userId);
        });

        // Check if we already sent notification
        const notificationCheck = await db
          .collection('notifications')
          .where('auctionId', '==', auctionDoc.id)
          .where('type', '==', 'auctionEnding')
          .limit(1)
          .get();

        if (!notificationCheck.empty) {
          continue; // Already notified
        }

        // Notify all bidders
        bidderIds.forEach(userId => {
          promises.push(
            createNotification({
              userId: userId,
              type: 'auctionEnding',
              title: 'Auction Ending Soon!',
              message: `The auction for "${auction.title}" is ending in less than 1 hour!`,
              auctionId: auctionDoc.id,
              auctionTitle: auction.title,
            })
          );
        });
      }

      await Promise.all(promises);

      console.log(`Successfully notified users about ${endingAuctions.size} ending auctions`);
      return null;
    } catch (error) {
      console.error('Error notifying ending auctions:', error);
      return null;
    }
  });

/**
 * Trigger notification when a bid is placed
 */
exports.onBidPlaced = functions.firestore
  .document('bids/{bidId}')
  .onCreate(async (snap, context) => {
    const bid = snap.data();
    
    try {
      // Get the auction
      const auctionDoc = await db.collection('auctions').doc(bid.auctionId).get();
      
      if (!auctionDoc.exists) {
        console.log('Auction not found');
        return null;
      }

      const auction = auctionDoc.data();

      // Notify previous highest bidder if exists and different from new bidder
      if (auction.highestBidUser && auction.highestBidUser !== bid.userId) {
        await createNotification({
          userId: auction.highestBidUser,
          type: 'outbid',
          title: 'You\'ve been outbid!',
          message: `Someone placed a higher bid of $${bid.bidAmount.toFixed(2)} on "${auction.title}"`,
          auctionId: bid.auctionId,
          auctionTitle: auction.title,
          amount: bid.bidAmount,
        });
      }

      // Notify bidder their bid was placed successfully
      await createNotification({
        userId: bid.userId,
        type: 'bidPlaced',
        title: 'Bid Placed Successfully',
        message: `Your bid of $${bid.bidAmount.toFixed(2)} on "${auction.title}" was placed successfully`,
        auctionId: bid.auctionId,
        auctionTitle: auction.title,
        amount: bid.bidAmount,
      });

      console.log('Bid notifications sent');
      return null;
    } catch (error) {
      console.error('Error in onBidPlaced:', error);
      return null;
    }
  });

/**
 * Helper function to create notification
 */
async function createNotification(data) {
  const notification = {
    userId: data.userId,
    type: data.type,
    title: data.title,
    message: data.message,
    auctionId: data.auctionId || null,
    auctionTitle: data.auctionTitle || null,
    amount: data.amount || null,
    seen: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  await db.collection('notifications').add(notification);
}

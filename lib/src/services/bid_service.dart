import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/bid_model.dart';
import '../models/auction_model.dart';
import 'notification_service.dart';

class BidService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();

  // Place a bid on an auction
  Future<void> placeBid({
    required String auctionId,
    required String userId,
    required double bidAmount,
  }) async {
    try {
      // Get current auction data
      final auctionDoc = await _firestore
          .collection('auctions')
          .doc(auctionId)
          .get();
      if (!auctionDoc.exists) {
        throw 'Auction not found';
      }

      final auction = AuctionModel.fromFirestore(auctionDoc);

      // Prevent bidding on own auction
      if (auction.createdBy == userId) {
        throw 'You cannot bid on your own auction';
      }

      // Validate auction is active
      if (!auction.isActive) {
        throw 'Auction has ended';
      }

      // Validate bid amount
      final currentHighestBid = auction.highestBid > 0
          ? auction.highestBid
          : auction.startingPrice;
      if (bidAmount <= currentHighestBid) {
        throw 'Bid must be higher than current highest bid';
      }

      // Use Firestore transaction for atomic bid placement
      await _firestore.runTransaction((transaction) async {
        // Re-fetch auction data in transaction
        final freshAuctionDoc = await transaction.get(auctionDoc.reference);
        final freshAuction = AuctionModel.fromFirestore(freshAuctionDoc);

        if (!freshAuction.isActive) {
          throw 'Auction has ended';
        }

        final freshHighestBid = freshAuction.highestBid > 0
            ? freshAuction.highestBid
            : freshAuction.startingPrice;
        if (bidAmount <= freshHighestBid) {
          throw 'Bid must be higher than current highest bid';
        }

        // Create bid document
        final bidData = {
          'auctionId': auctionId,
          'userId': userId,
          'bidAmount': bidAmount,
          'timestamp': DateTime.now(),
        };

        final bidRef = _firestore.collection('bids').doc();
        transaction.set(bidRef, bidData);

        // Update auction with new highest bid and bidder
        transaction.update(auctionDoc.reference, {
          'highestBid': bidAmount,
          'highestBidUser': userId,
        });

        // Send notification to previous highest bidder if exists
        if (freshAuction.highestBidUser != null &&
            freshAuction.highestBidUser != userId) {
          _notificationService.notifyOutbid(
            userId: freshAuction.highestBidUser!,
            auctionId: auctionId,
            auctionTitle: freshAuction.title,
            newBidAmount: bidAmount,
          );
        }
      });

      // Notify the bidder that their bid was placed successfully
      await _notificationService.notifyBidPlaced(
        userId: userId,
        auctionId: auctionId,
        auctionTitle: auction.title,
        bidAmount: bidAmount,
      );
    } catch (e) {
      throw 'Failed to place bid: $e';
    }
  }

  // Get bids for an auction
  Stream<List<Bid>> getAuctionBids(String auctionId) {
    return _firestore
        .collection('bids')
        .where('auctionId', isEqualTo: auctionId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Bid.fromFirestore(doc)).toList();
        });
  }

  // Get user's bids
  Stream<List<Bid>> getUserBids(String userId) {
    return _firestore
        .collection('bids')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Bid.fromFirestore(doc)).toList();
        });
  }

  // Get highest bid for an auction
  Future<Bid?> getHighestBid(String auctionId) async {
    try {
      final snapshot = await _firestore
          .collection('bids')
          .where('auctionId', isEqualTo: auctionId)
          .orderBy('bidAmount', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return Bid.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw 'Failed to get highest bid: $e';
    }
  }

  // Get bid count for an auction
  Future<int> getBidCount(String auctionId) async {
    try {
      final snapshot = await _firestore
          .collection('bids')
          .where('auctionId', isEqualTo: auctionId)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      throw 'Failed to get bid count: $e';
    }
  }

  // Check if user has bid on auction
  Future<bool> hasUserBidOnAuction(String userId, String auctionId) async {
    try {
      final snapshot = await _firestore
          .collection('bids')
          .where('userId', isEqualTo: userId)
          .where('auctionId', isEqualTo: auctionId)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      throw 'Failed to check user bid: $e';
    }
  }

  // Get user's highest bid on an auction
  Future<Bid?> getUserHighestBidOnAuction(
    String userId,
    String auctionId,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('bids')
          .where('userId', isEqualTo: userId)
          .where('auctionId', isEqualTo: auctionId)
          .orderBy('bidAmount', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return Bid.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw 'Failed to get user highest bid: $e';
    }
  }

  // Get recent bids across all auctions (for activity feed)
  Stream<List<Bid>> getRecentBids({int limit = 20}) {
    return _firestore
        .collection('bids')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Bid.fromFirestore(doc)).toList();
        });
  }

  // Validate bid amount
  Future<bool> isValidBidAmount(String auctionId, double bidAmount) async {
    try {
      final auction = await _firestore
          .collection('auctions')
          .doc(auctionId)
          .get();
      if (!auction.exists) return false;

      final auctionData = AuctionModel.fromFirestore(auction);
      final currentHighestBid = auctionData.highestBid > 0
          ? auctionData.highestBid
          : auctionData.startingPrice;

      return bidAmount > currentHighestBid && auctionData.isActive;
    } catch (e) {
      return false;
    }
  }

  // Get bid statistics for an auction
  Future<Map<String, dynamic>> getBidStatistics(String auctionId) async {
    try {
      final bids = await _firestore
          .collection('bids')
          .where('auctionId', isEqualTo: auctionId)
          .get();

      if (bids.docs.isEmpty) {
        return {
          'totalBids': 0,
          'uniqueBidders': 0,
          'highestBid': 0.0,
          'averageBid': 0.0,
        };
      }

      final bidList = bids.docs.map((doc) => Bid.fromFirestore(doc)).toList();
      final uniqueBidders = bidList.map((bid) => bid.userId).toSet().length;
      final highestBid = bidList
          .map((bid) => bid.bidAmount)
          .reduce((a, b) => a > b ? a : b);
      final averageBid =
          bidList.map((bid) => bid.bidAmount).reduce((a, b) => a + b) /
          bidList.length;

      return {
        'totalBids': bidList.length,
        'uniqueBidders': uniqueBidders,
        'highestBid': highestBid,
        'averageBid': averageBid,
      };
    } catch (e) {
      throw 'Failed to get bid statistics: $e';
    }
  }

  // Delete a bid (only by the user who placed it)
  Future<void> deleteBid(String bidId) async {
    try {
      await _firestore.collection('bids').doc(bidId).delete();
    } catch (e) {
      throw 'Failed to delete bid: $e';
    }
  }

  // Get user's bids with auction details
  Future<List<Map<String, dynamic>>> getUserBidsWithAuctions(
    String userId,
  ) async {
    try {
      final bidsSnapshot = await _firestore
          .collection('bids')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .get();

      final bidsWithAuctions = <Map<String, dynamic>>[];

      for (final bidDoc in bidsSnapshot.docs) {
        try {
          final bid = Bid.fromFirestore(bidDoc);
          final auctionDoc = await _firestore
              .collection('auctions')
              .doc(bid.auctionId)
              .get();

          if (auctionDoc.exists) {
            final auction = AuctionModel.fromFirestore(auctionDoc);
            bidsWithAuctions.add({'bid': bid, 'auction': auction});
          }
        } catch (e) {
          // Skip this bid if there's an error parsing it
          continue;
        }
      }

      return bidsWithAuctions;
    } catch (e) {
      throw 'Failed to get user bids with auctions: $e';
    }
  }
}

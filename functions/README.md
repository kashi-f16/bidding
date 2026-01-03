# Firebase Cloud Functions Setup

## Installation

1. Install Node.js dependencies:
```bash
cd functions
npm install
```

## Deployment

Deploy all functions to Firebase:
```bash
firebase deploy --only functions
```

Deploy specific function:
```bash
firebase deploy --only functions:checkExpiredAuctions
firebase deploy --only functions:notifyAuctionEnding
firebase deploy --only functions:onBidPlaced
```

## Functions Overview

### 1. checkExpiredAuctions (Scheduled)
- **Schedule**: Runs every 1 minute
- **Purpose**: Closes expired auctions and notifies winners/losers
- **Triggers**: 
  - Changes auction status from 'active' to 'ended'
  - Sends 'auctionWon' notification to winner
  - Sends 'auctionLost' notification to other bidders

### 2. notifyAuctionEnding (Scheduled)
- **Schedule**: Runs every 10 minutes
- **Purpose**: Notifies bidders when auction is ending within 1 hour
- **Triggers**: 
  - Sends 'auctionEnding' notification to all bidders
  - Only sends once per auction

### 3. onBidPlaced (Firestore Trigger)
- **Trigger**: When a new document is created in 'bids' collection
- **Purpose**: Notifies users when bids are placed
- **Triggers**:
  - Sends 'outbid' notification to previous highest bidder
  - Sends 'bidPlaced' confirmation to the bidder

## Notification Types

- `outbid` - You've been outbid by another user
- `auctionWon` - You won the auction
- `auctionLost` - Auction ended, you didn't win
- `auctionEnding` - Auction ending in less than 1 hour
- `bidPlaced` - Your bid was placed successfully

## Local Testing

Test functions locally with Firebase emulator:
```bash
cd functions
npm run serve
```

## View Logs

```bash
firebase functions:log
```

## Notes

- Functions require Firebase Blaze (pay-as-you-go) plan for scheduled functions
- Scheduled functions use Cloud Scheduler
- Make sure Firestore indexes are created if queries fail

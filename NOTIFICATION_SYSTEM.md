# Notification System Implementation

## Overview
This document describes the manual notification system implemented as an alternative to Firebase Cloud Functions (which requires a Blaze plan).

## Architecture

### AuctionMonitorService
Located in: `lib/src/services/auction_monitor_service.dart`

This service runs in the Flutter app and monitors auctions for expiration and ending-soon events.

**Key Features:**
- Runs a timer that checks auctions every 30 seconds
- Automatically closes expired auctions
- Notifies winners and losers when auctions end
- Notifies bidders when auctions are ending soon (within 1 hour)
- Tracks processed auctions to avoid duplicate notifications

**Methods:**
- `startMonitoring()` - Starts the periodic checking timer
- `stopMonitoring()` - Stops the timer
- `checkNow()` - Manually trigger checks (useful for testing)
- `clearCache()` - Clear processed auction cache (useful for testing)

### Integration Points

1. **Main Shell** (`lib/src/ui/screens/main_shell.dart`)
   - Service starts when user logs in and MainShell initializes
   - Service stops when MainShell is disposed
   - Uses Riverpod's `auctionMonitorServiceProvider`

2. **Bid Service** (`lib/src/services/bid_service.dart`)
   - Notifies bidders when they're outbid (existing functionality)
   - **NEW**: Notifies bidders when their bid is placed successfully

3. **Notification Service** (`lib/src/services/notification_service.dart`)
   - **NEW**: Added `notifyBidPlaced()` method
   - Existing methods: `notifyOutbid()`, `notifyAuctionWon()`, `notifyAuctionLost()`, `notifyAuctionEnding()`

## Notification Types

The system supports the following notification types:

1. **bidPlaced** - Confirmation when user places a bid
2. **outbid** - Alert when another user outbids you
3. **auctionWon** - Notification when you win an auction
4. **auctionLost** - Notification when you lose an auction
5. **auctionEnding** - Alert when auction is ending within 1 hour
6. **auctionEnded** - Notification when an auction expires
7. **general** - General purpose notifications

## How It Works

### Auction Expiration Flow
1. Timer fires every 30 seconds
2. Queries Firestore for auctions where:
   - `endTime <= now`
   - `status == 'active'`
3. For each expired auction:
   - Updates status to 'closed'
   - Notifies winner (highest bidder)
   - Notifies all other bidders they lost
   - Marks auction as processed

### Ending Soon Flow
1. Timer fires every 30 seconds
2. Queries Firestore for auctions where:
   - `endTime > now AND endTime <= now + 1 hour`
   - `status == 'active'`
3. For each auction:
   - Gets all bidders
   - Notifies each bidder auction is ending soon
   - Marks auction as notified

### Bid Placement Flow
1. User places bid
2. Transaction updates auction with new highest bid
3. Previous highest bidder gets "outbid" notification
4. Current bidder gets "bid placed" confirmation notification

## Limitations

⚠️ **Important Limitations of Manual Approach:**

1. **App Must Be Open**: Notifications only trigger when the app is running
2. **Single User**: Only works for the currently logged-in user's app instance
3. **Delay**: Up to 30-second delay before notifications fire
4. **Battery Usage**: Timer runs continuously while app is open
5. **Not Scalable**: Each user's app independently checks all auctions

## Cloud Functions Alternative

For production use, it's recommended to upgrade to Firebase Blaze plan and use Cloud Functions instead. The functions are already implemented in `functions/index.js`:

- `checkExpiredAuctions` - Runs every 1 minute
- `notifyAuctionEnding` - Runs every 10 minutes  
- `onBidPlaced` - Triggered on new bids

**To Deploy Cloud Functions:**
```bash
cd functions
npm install
firebase deploy --only functions
```

**Benefits of Cloud Functions:**
- Works even when app is closed
- Centralized processing (runs once, not per user)
- More reliable and timely
- Lower battery usage on client devices
- Proper scalability for multiple users

## Testing

To test the notification system:

1. **Create Test Auction**: Create an auction that expires in 2 minutes
2. **Place Bids**: Place bids from different accounts
3. **Check Notifications**: 
   - Bidders should receive "bid placed" confirmations immediately
   - Previous bidders should receive "outbid" notifications
   - Within 1 hour of expiration, bidders receive "ending soon" alerts
   - When expired, winner receives "auction won" and losers receive "auction lost"

**Manual Testing:**
```dart
// In any screen with ref access:
final monitorService = ref.read(auctionMonitorServiceProvider);

// Force immediate check (don't wait 30 seconds)
await monitorService.checkNow();

// Clear cache to re-process auctions
monitorService.clearCache();
```

## Future Improvements

1. **Background Processing**: Use platform-specific background tasks (WorkManager on Android, BackgroundFetch on iOS)
2. **Push Notifications**: Integrate FCM for actual push notifications to devices
3. **Upgrade to Blaze**: Deploy Cloud Functions for production-ready solution
4. **WebSocket/SSE**: Consider real-time updates using WebSockets or Server-Sent Events
5. **Caching Strategy**: Implement more sophisticated caching to reduce Firestore reads

## Files Modified

- `lib/src/services/auction_monitor_service.dart` - Main monitoring service (updated implementation)
- `lib/src/services/notification_service.dart` - Added `notifyBidPlaced()` method
- `lib/src/services/bid_service.dart` - Added bid confirmation notification
- `lib/src/ui/screens/main_shell.dart` - Integrated monitoring service lifecycle
- `functions/index.js` - Cloud Functions implementation (ready for Blaze plan)

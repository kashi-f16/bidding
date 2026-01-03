import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auction_viewmodel.dart';
import '../models/bid_model.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

final bidViewModelProvider = Provider(
  (ref) => BidViewModel(
    ref.watch(firestoreServiceProvider),
    ref.watch(notificationServiceProvider),
  ),
);

class BidViewModel {
  final FirestoreService _db;
  final NotificationService _notificationService;

  BidViewModel(this._db, this._notificationService);

  Stream<List<Bid>> watchBids(String auctionId) =>
      _db.streamBidsForAuction(auctionId);

  Future<void> placeBid(
    String auctionId,
    String auctionTitle,
    Map<String, dynamic> payload,
  ) async {
    final previousBidder = await _db.placeBid(auctionId, payload);

    // Notify the previous highest bidder that they've been outbid
    if (previousBidder != null &&
        previousBidder.isNotEmpty &&
        previousBidder != payload['userId']) {
      await _notificationService.notifyOutbid(
        userId: previousBidder,
        auctionId: auctionId,
        auctionTitle: auctionTitle,
        newBidAmount: (payload['amount'] as num).toDouble(),
      );
    }
  }
}

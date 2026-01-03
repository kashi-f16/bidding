import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/bid_model.dart';
import 'auction_provider.dart';

// Stream bids for a specific auction
final bidsForAuctionProvider = StreamProvider.family<List<Bid>, String>((
  ref,
  auctionId,
) {
  final firestoreService = ref.watch(firestoreServiceProvider);
  return firestoreService.streamBidsForAuction(auctionId);
});

// Get user's bid history
final userBidsProvider = StreamProvider.family<List<Bid>, String>((
  ref,
  userId,
) async* {
  final firestoreService = ref.watch(firestoreServiceProvider);
  final auctions = await ref.watch(auctionsStreamProvider.future);

  final List<Bid> userBids = [];
  for (final auction in auctions) {
    final bids = await firestoreService.streamBidsForAuction(auction.id).first;
    userBids.addAll(bids.where((bid) => bid.userId == userId));
  }

  userBids.sort((a, b) => b.timestamp.compareTo(a.timestamp));
  yield userBids;
});

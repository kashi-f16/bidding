import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/auction_model.dart';
import '../services/firestore_service.dart';

final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);

// Stream all auctions - cached until manually invalidated
final auctionsStreamProvider = StreamProvider<List<AuctionModel>>((ref) {
  final firestoreService = ref.watch(firestoreServiceProvider);

  return firestoreService.streamAuctions().handleError((error) {
    throw error;
  });
});

// Filter auctions by category
final auctionsByCategoryProvider = Provider.family<List<AuctionModel>, String>((
  ref,
  category,
) {
  final auctions = ref.watch(auctionsStreamProvider);
  return auctions.when(
    data: (list) {
      if (category.isEmpty || category == 'All') return list;
      return list.where((auction) => auction.category == category).toList();
    },
    loading: () => [],
    error: (_, __) => [],
  );
});

// Search auctions by query
final searchAuctionsProvider = Provider.family<List<AuctionModel>, String>((
  ref,
  query,
) {
  final auctions = ref.watch(auctionsStreamProvider);
  return auctions.when(
    data: (list) {
      if (query.isEmpty) return list;
      final lowerQuery = query.toLowerCase();
      return list.where((auction) {
        return auction.title.toLowerCase().contains(lowerQuery) ||
            auction.description.toLowerCase().contains(lowerQuery) ||
            auction.keywords.any(
              (keyword) => keyword.toLowerCase().contains(lowerQuery),
            );
      }).toList();
    },
    loading: () => [],
    error: (_, __) => [],
  );
});

// Get active auctions only
final activeAuctionsProvider = Provider<List<AuctionModel>>((ref) {
  final auctions = ref.watch(auctionsStreamProvider);
  final now = DateTime.now();
  return auctions.when(
    data: (list) => list
        .where(
          (auction) =>
              auction.status == AuctionStatus.active &&
              auction.endTime.isAfter(now),
        )
        .toList(),
    loading: () => [],
    error: (_, __) => [],
  );
});

// Get user's created auctions
final userAuctionsProvider = StreamProvider.family<List<AuctionModel>, String>((
  ref,
  userId,
) {
  final firestoreService = ref.watch(firestoreServiceProvider);
  return firestoreService.streamUserAuctions(userId);
});

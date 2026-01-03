import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/auction_model.dart';

/// Service for managing user's favorite/liked auctions
class WatchlistService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Add auction to watchlist
  Future<void> addToWatchlist({
    required String userId,
    required String auctionId,
  }) async {
    try {
      // Check if already in watchlist
      final existing = await _firestore
          .collection('watchlist')
          .where('userId', isEqualTo: userId)
          .where('auctionId', isEqualTo: auctionId)
          .get();

      if (existing.docs.isEmpty) {
        await _firestore.collection('watchlist').add({
          'userId': userId,
          'auctionId': auctionId,
          'addedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      throw 'Failed to add to watchlist: $e';
    }
  }

  /// Remove auction from watchlist
  Future<void> removeFromWatchlist({
    required String userId,
    required String auctionId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('watchlist')
          .where('userId', isEqualTo: userId)
          .where('auctionId', isEqualTo: auctionId)
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      throw 'Failed to remove from watchlist: $e';
    }
  }

  /// Toggle watchlist status
  Future<bool> toggleWatchlist({
    required String userId,
    required String auctionId,
  }) async {
    try {
      final isInWatchlist = await checkWatchlist(
        userId: userId,
        auctionId: auctionId,
      );

      if (isInWatchlist) {
        await removeFromWatchlist(userId: userId, auctionId: auctionId);
        return false;
      } else {
        await addToWatchlist(userId: userId, auctionId: auctionId);
        return true;
      }
    } catch (e) {
      throw 'Failed to toggle watchlist: $e';
    }
  }

  /// Check if auction is in watchlist
  Future<bool> checkWatchlist({
    required String userId,
    required String auctionId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('watchlist')
          .where('userId', isEqualTo: userId)
          .where('auctionId', isEqualTo: auctionId)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      throw 'Failed to check watchlist: $e';
    }
  }

  /// Get user's watchlist as stream
  Stream<List<String>> getWatchlistStream(String userId) {
    return _firestore
        .collection('watchlist')
        .where('userId', isEqualTo: userId)
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => doc.data()['auctionId'] as String)
              .toList();
        });
  }

  /// Get watchlist with auction details
  Future<List<AuctionModel>> getWatchlistWithAuctions(String userId) async {
    try {
      final watchlistSnapshot = await _firestore
          .collection('watchlist')
          .where('userId', isEqualTo: userId)
          .orderBy('addedAt', descending: true)
          .get();

      final List<AuctionModel> auctions = [];

      for (final doc in watchlistSnapshot.docs) {
        final auctionId = doc.data()['auctionId'] as String;
        final auctionDoc = await _firestore
            .collection('auctions')
            .doc(auctionId)
            .get();

        if (auctionDoc.exists) {
          auctions.add(AuctionModel.fromFirestore(auctionDoc));
        }
      }

      return auctions;
    } catch (e) {
      throw 'Failed to get watchlist with auctions: $e';
    }
  }

  /// Get watchlist with auction details as stream
  Stream<List<AuctionModel>> getWatchlistWithAuctionsStream(String userId) {
    return _firestore
        .collection('watchlist')
        .where('userId', isEqualTo: userId)
        .orderBy('addedAt', descending: true)
        .snapshots()
        .asyncMap((watchlistSnapshot) async {
          final List<AuctionModel> auctions = [];

          for (final doc in watchlistSnapshot.docs) {
            final auctionId = doc.data()['auctionId'] as String;
            final auctionDoc = await _firestore
                .collection('auctions')
                .doc(auctionId)
                .get();

            if (auctionDoc.exists) {
              auctions.add(AuctionModel.fromFirestore(auctionDoc));
            }
          }

          return auctions;
        });
  }

  /// Get watchlist count
  Future<int> getWatchlistCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('watchlist')
          .where('userId', isEqualTo: userId)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      throw 'Failed to get watchlist count: $e';
    }
  }
}

// Riverpod provider
final watchlistServiceProvider = Provider<WatchlistService>((ref) {
  return WatchlistService();
});

// Provider for watchlist stream
final watchlistStreamProvider = StreamProvider.family<List<String>, String>((
  ref,
  userId,
) {
  final service = ref.watch(watchlistServiceProvider);
  return service.getWatchlistStream(userId);
});

// Provider for watchlist with auctions stream
final watchlistWithAuctionsStreamProvider =
    StreamProvider.family<List<AuctionModel>, String>((ref, userId) {
      final service = ref.watch(watchlistServiceProvider);
      return service.getWatchlistWithAuctionsStream(userId);
    });

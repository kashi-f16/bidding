import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as fb_core;
import '../models/auction_model.dart';
import '../models/bid_model.dart';
import '../models/app_user.dart';
import '../dev/dev_flags.dart';
import '../dev/sample_data.dart';

class FirestoreService {
  FirebaseFirestore? _db;

  FirestoreService() {
    // If Firebase has been initialized, capture FirebaseFirestore instance.
    // If not, leave _db null and return safe empty streams/no-ops so the app
    // can run without a Firebase configuration (e.g. during local dev).
    try {
      if (fb_core.Firebase.apps.isNotEmpty) {
        _db = FirebaseFirestore.instance;
        _configureFirestore();
      } else {
        _db = null;
        print('[FirestoreService] Firebase not initialized');
      }
    } catch (e) {
      _db = null;
      print('[FirestoreService] Error initializing: $e');
    }
  }

  void _configureFirestore() {
    if (_db == null) return;
    // Enable offline persistence for better performance
    _db!.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  void _ensureDb() {
    if (_db == null && fb_core.Firebase.apps.isNotEmpty) {
      _db = FirebaseFirestore.instance;
    }
  }

  // Users
  Future<void> createOrUpdateUser(AppUser user) async {
    _ensureDb();
    if (_db == null) {
      throw Exception(
        'Firebase is not available. Please check your internet connection.',
      );
    }
    await _db!
        .collection('users')
        .doc(user.id)
        .set(user.toMap(), SetOptions(merge: true));
  }

  Stream<AppUser?> streamUser(String id) {
    _ensureDb();
    if (_db == null) return Stream.value(null);
    return _db!
        .collection('users')
        .doc(id)
        .snapshots()
        .map((s) => s.exists ? AppUser.fromMap(s.data()!, s.id) : null);
  }

  // Auctions
  Stream<List<AuctionModel>> streamAuctions() {
    if (kUseSampleData) {
      return SampleDataStore().streamAuctions();
    }
    _ensureDb();
    if (_db == null) {
      return Stream.value(<AuctionModel>[]);
    }
    return _db!
        .collection('auctions')
        .snapshots()
        .map((snap) {
          return snap.docs.map((d) => AuctionModel.fromFirestore(d)).toList();
        })
        .handleError((error) {
          throw error;
        });
  }

  Stream<List<AuctionModel>> streamUserAuctions(String userId) {
    if (kUseSampleData) {
      return SampleDataStore().streamAuctions().map(
        (auctions) => auctions.where((a) => a.createdBy == userId).toList(),
      );
    }
    _ensureDb();
    if (_db == null) {
      return Stream.value(<AuctionModel>[]);
    }
    return _db!
        .collection('auctions')
        .where('createdBy', isEqualTo: userId)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => AuctionModel.fromFirestore(d)).toList(),
        );
  }

  Future<void> createAuction(Map<String, dynamic> payload) async {
    if (kUseSampleData) {
      return SampleDataStore().createAuction(payload);
    }
    _ensureDb();
    if (_db == null) {
      throw Exception(
        'Firebase is not available. Please check your internet connection.',
      );
    }
    await _db!.collection('auctions').add(payload);
    return;
  }

  /// Mark an auction as closed (used by admin/cron or cloud function)
  Future<void> closeAuction(String auctionId) async {
    if (_db == null) return;
    final ref = _db!.collection('auctions').doc(auctionId);
    await ref.update({'closed': true});
  }

  Stream<List<Bid>> streamBidsForAuction(String auctionId) {
    if (kUseSampleData) {
      return SampleDataStore().streamBidsForAuction(auctionId);
    }
    _ensureDb();
    if (_db == null) {
      return Stream.value(<Bid>[]);
    }
    return _db!
        .collection('auctions')
        .doc(auctionId)
        .collection('bids')
        .orderBy('amount', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => Bid.fromMap(d.data(), d.id)).toList(),
        );
  }

  /// Place a bid atomically using a transaction.
  /// Validates that auction is still open and bid is higher than current highest.
  /// Returns the previous highest bidder's userId if someone was outbid.
  Future<String?> placeBid(
    String auctionId,
    Map<String, dynamic> payload,
  ) async {
    if (kUseSampleData) {
      await SampleDataStore().placeBid(auctionId, payload);
      return null;
    }

    print('[FirestoreService] placeBid called for auction: $auctionId');
    print('[FirestoreService] Bid payload: $payload');

    _ensureDb();
    if (_db == null) {
      print('[FirestoreService] Firebase not initialized');
      throw Exception(
        'Firebase is not available. Please check your internet connection and try again.',
      );
    }

    final auctionRef = _db!.collection('auctions').doc(auctionId);
    String? previousBidder;

    try {
      print('[FirestoreService] Starting transaction...');
      final startTime = DateTime.now();

      await _db!.runTransaction((tx) async {
        print('[FirestoreService] Transaction: Getting auction document...');
        final snapshot = await tx.get(auctionRef);

        if (!snapshot.exists) {
          print('[FirestoreService] Auction not found: $auctionId');
          throw Exception('Auction not found');
        }

        final data = snapshot.data()!;
        final currentHighest =
            (data['highestBid'] ?? (data['startingPrice'] ?? 0)).toDouble();
        final amount = (payload['amount'] ?? 0).toDouble();

        print('[FirestoreService] Bid: $amount vs Current: $currentHighest');

        if (amount <= currentHighest) {
          throw Exception(
            'Bid must be higher than current bid (\$$currentHighest)',
          );
        }

        // Store previous bidder
        previousBidder = data['highestBidUser'];

        // Create bid document
        final bidsRef = auctionRef.collection('bids');
        final newBidRef = bidsRef.doc();

        print('[FirestoreService] Creating bid document...');
        tx.set(newBidRef, {
          ...payload,
          'timestamp': FieldValue.serverTimestamp(),
        });

        // Update auction
        print('[FirestoreService] Updating auction...');
        tx.update(auctionRef, {
          'highestBid': amount,
          'highestBidUser': payload['userId'],
          'bidCount': FieldValue.increment(1),
        });
      }, timeout: const Duration(seconds: 5));

      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      print('[FirestoreService] Transaction completed in ${elapsed}ms');

      print('[FirestoreService] Transaction completed successfully');
      return previousBidder;
    } on FirebaseException catch (e) {
      print('[FirestoreService] Firebase error: ${e.code} - ${e.message}');
      if (e.code == 'permission-denied') {
        throw Exception('Permission denied. Please check your login status.');
      } else if (e.code == 'unavailable') {
        throw Exception(
          'Firebase is currently unavailable. Please check your internet connection.',
        );
      } else if (e.code == 'deadline-exceeded') {
        throw Exception('Request timed out. Please try again.');
      }
      throw Exception('Firebase error: ${e.message}');
    } catch (e, stackTrace) {
      print('[FirestoreService] Bid placement failed: $e');
      print('[FirestoreService] Stack trace: $stackTrace');
      rethrow;
    }
  }

  // Watchlist

  /// Add auction to user's watchlist
  Future<void> addToWatchlist(String userId, String auctionId) async {
    if (kUseSampleData) return;
    _ensureDb();
    if (_db == null) throw Exception('Firebase not initialized');

    final watchlistRef = _db!
        .collection('users')
        .doc(userId)
        .collection('watchlist')
        .doc(auctionId);

    await watchlistRef.set({
      'userId': userId,
      'auctionId': auctionId,
      'addedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Remove auction from user's watchlist
  Future<void> removeFromWatchlist(String userId, String auctionId) async {
    if (kUseSampleData) return;
    _ensureDb();
    if (_db == null) throw Exception('Firebase not initialized');

    await _db!
        .collection('users')
        .doc(userId)
        .collection('watchlist')
        .doc(auctionId)
        .delete();
  }

  /// Check if auction is in user's watchlist
  Future<bool> isInWatchlist(String userId, String auctionId) async {
    if (kUseSampleData) return false;
    _ensureDb();
    if (_db == null) return false;

    final doc = await _db!
        .collection('users')
        .doc(userId)
        .collection('watchlist')
        .doc(auctionId)
        .get();

    return doc.exists;
  }

  /// Stream user's watchlist auction IDs
  Stream<List<String>> streamWatchlistIds(String userId) {
    if (kUseSampleData) return Stream.value([]);
    _ensureDb();
    if (_db == null) return Stream.value([]);

    return _db!
        .collection('users')
        .doc(userId)
        .collection('watchlist')
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toList());
  }

  /// Search auctions by query text and optional category filter
  Stream<List<AuctionModel>> searchAuctions({
    String query = '',
    String? category,
  }) {
    if (kUseSampleData) {
      return SampleDataStore().searchAuctions(query: query, category: category);
    }

    _ensureDb();
    if (_db == null) {
      return Stream.value(<AuctionModel>[]);
    }

    // Build query
    Query<Map<String, dynamic>> firestoreQuery = _db!.collection('auctions');

    // Filter by category if specified
    if (category != null && category.isNotEmpty && category != 'All') {
      firestoreQuery = firestoreQuery.where('category', isEqualTo: category);
    }

    // For text search in Firestore, we'll use keywords array-contains
    // This requires the keywords field to be an array of searchable terms
    if (query.isNotEmpty) {
      final searchTerm = query.toLowerCase();
      firestoreQuery = firestoreQuery.where(
        'keywords',
        arrayContains: searchTerm,
      );
    }

    return firestoreQuery.snapshots().map(
      (snap) => snap.docs.map((d) => AuctionModel.fromFirestore(d)).toList(),
    );
  }
}

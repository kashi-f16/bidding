import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../models/auction_model.dart';
import '../models/bid_model.dart';
import '../services/auction_service.dart';
import '../services/bid_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

// Firestore Service Provider
final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);

// Auctions Stream Provider
final auctionsStreamProvider = StreamProvider<List<AuctionModel>>((ref) {
  final firestoreService = ref.watch(firestoreServiceProvider);
  return firestoreService.streamAuctions();
});

class AuctionViewModel extends ChangeNotifier {
  final AuctionService _auctionService = AuctionService();
  final BidService _bidService = BidService();
  final AuthService _authService = AuthService();

  List<AuctionModel> _auctions = [];
  List<AuctionModel> _userAuctions = [];
  AuctionModel? _selectedAuction;
  List<Bid> _auctionBids = [];
  bool _isLoading = false;
  String? _error;

  List<AuctionModel> get auctions => _auctions;
  List<AuctionModel> get userAuctions => _userAuctions;
  AuctionModel? get selectedAuction => _selectedAuction;
  List<Bid> get auctionBids => _auctionBids;
  bool get isLoading => _isLoading;
  String? get error => _error;

  AuctionViewModel() {
    loadAuctions();
  }

  Future<void> loadAuctions() async {
    _setLoading(true);
    try {
      // Load active auctions
      _auctions = await _auctionService.getActiveAuctions().first;
      _error = null;
    } catch (e) {
      _error = 'Failed to load auctions: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadUserAuctions() async {
    final user = _authService.currentUser;
    if (user == null) return;

    _setLoading(true);
    try {
      _userAuctions = await _auctionService.getUserAuctions(user.uid).first;
      _error = null;
    } catch (e) {
      _error = 'Failed to load user auctions: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> createAuction({
    required String title,
    required String description,
    required List<XFile> images,
    required double startingPrice,
    required String category,
    required DateTime endTime,
  }) async {
    final user = _authService.currentUser;
    if (user == null) return false;

    _setLoading(true);
    try {
      await _auctionService.createAuction(
        title: title,
        description: description,
        images: images,
        startingPrice: startingPrice,
        category: category,
        endTime: endTime,
        createdBy: user.uid,
      );

      // Reload auctions
      await loadAuctions();
      await loadUserAuctions();
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> selectAuction(String auctionId) async {
    _setLoading(true);
    try {
      _selectedAuction = await _auctionService.getAuctionById(auctionId);
      if (_selectedAuction != null) {
        await loadAuctionBids(auctionId);
      }
      _error = null;
    } catch (e) {
      _error = 'Failed to load auction: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadAuctionBids(String auctionId) async {
    try {
      _auctionBids = await _bidService.getAuctionBids(auctionId).first;
    } catch (e) {
      _error = 'Failed to load bids: $e';
    }
    notifyListeners();
  }

  Future<bool> placeBid(String auctionId, double bidAmount) async {
    final user = _authService.currentUser;
    if (user == null) return false;

    _setLoading(true);
    try {
      await _bidService.placeBid(
        auctionId: auctionId,
        userId: user.uid,
        bidAmount: bidAmount,
      );

      // Reload auction and bids
      await selectAuction(auctionId);
      await loadAuctions(); // Refresh the auctions list
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateAuction({
    required String auctionId,
    String? title,
    String? description,
    List<XFile>? images,
    double? startingPrice,
    String? category,
    DateTime? endTime,
  }) async {
    final user = _authService.currentUser;
    if (user == null) return false;

    _setLoading(true);
    try {
      await _auctionService.updateAuction(
        auctionId: auctionId,
        userId: user.uid,
        title: title,
        description: description,
        newImages: images,
        startingPrice: startingPrice,
        category: category,
        endTime: endTime,
      );

      // Reload auctions
      await loadAuctions();
      await loadUserAuctions();
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> deleteAuction(String auctionId) async {
    final user = _authService.currentUser;
    if (user == null) return false;

    _setLoading(true);
    try {
      await _auctionService.deleteAuction(auctionId, user.uid);

      // Reload auctions
      await loadAuctions();
      await loadUserAuctions();
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> endAuction(String auctionId) async {
    final user = _authService.currentUser;
    if (user == null) return false;

    _setLoading(true);
    try {
      await _auctionService.endAuction(auctionId, user.uid);

      // Reload auctions
      await loadAuctions();
      await loadUserAuctions();
      _error = null;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<List<AuctionModel>> searchAuctions(String query) async {
    _setLoading(true);
    try {
      final results = await _auctionService.searchAuctions(query);
      _error = null;
      return results;
    } catch (e) {
      _error = e.toString();
      return [];
    } finally {
      _setLoading(false);
    }
  }

  Future<List<AuctionModel>> getAuctionsByCategory(String category) async {
    _setLoading(true);
    try {
      final results = await _auctionService
          .getAuctionsByCategory(category)
          .first;
      _error = null;
      return results;
    } catch (e) {
      _error = e.toString();
      return [];
    } finally {
      _setLoading(false);
    }
  }

  Future<List<String>> getCategories() async {
    try {
      return await _auctionService.getCategories();
    } catch (e) {
      _error = e.toString();
      return [
        'Electronics',
        'Vehicles',
        'Real Estate',
        'Art',
        'Collectibles',
        'Other',
      ];
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}

// AuctionViewModel Provider
final auctionViewModelProvider = Provider<AuctionViewModel>(
  (ref) => AuctionViewModel(),
);

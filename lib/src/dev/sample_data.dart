import 'dart:async';
import '../models/auction_model.dart';
import '../models/bid_model.dart';

/// In-memory data store for demo purposes when Firebase is not configured.
/// Provides sample auctions and bids to populate the UI.
class SampleDataStore {
  static final SampleDataStore _instance = SampleDataStore._();
  factory SampleDataStore() => _instance;
  SampleDataStore._();

  final _auctionsController = StreamController<List<AuctionModel>>.broadcast();
  final Map<String, StreamController<List<Bid>>> _bidControllers = {};

  List<AuctionModel> _auctions = [];
  final Map<String, List<Bid>> _bids = {};

  void initialize() {
    _auctions = [
      AuctionModel(
        id: '1',
        title: 'Vintage Nike Air Jordans',
        description:
            'Authentic 1985 Air Jordan 1 in excellent condition. Comes with original box and certificate of authenticity. A collector\'s dream piece.',
        imageUrls: [
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=800',
        ],
        startingPrice: 250.0,
        highestBid: 320.0,
        highestBidUser: 'John D.',
        bidCount: 8,
        keywords: ['nike', 'shoes', 'jordans', 'vintage', 'sneakers'],
        category: 'Fashion',
        endTime: DateTime.now().add(const Duration(hours: 5)),
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        createdBy: 'seller1',
        status: AuctionStatus.active,
      ),
      AuctionModel(
        id: '2',
        title: 'Luxury Swiss Watch',
        description:
            'Rolex Submariner Date from 2020, mint condition with all papers and box. Perfect for watch collectors and enthusiasts.',
        imageUrls: [
          'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800',
        ],
        startingPrice: 5000.0,
        highestBid: 5500.0,
        highestBidUser: 'Mike R.',
        bidCount: 12,
        keywords: ['rolex', 'watch', 'luxury', 'swiss', 'timepiece'],
        category: 'Jewelry',
        endTime: DateTime.now().add(const Duration(hours: 12)),
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        createdBy: 'seller2',
        status: AuctionStatus.active,
      ),
      AuctionModel(
        id: '3',
        title: 'Designer Handbag',
        description:
            'Limited edition Louis Vuitton bag from the 2023 collection. Never used, perfect condition with dust bag and authenticity card.',
        imageUrls: [
          'https://images.unsplash.com/photo-1584917865442-de89df76afd3?w=800',
        ],
        startingPrice: 1200.0,
        highestBid: 1450.0,
        highestBidUser: 'Emily S.',
        bidCount: 6,
        keywords: ['louis vuitton', 'handbag', 'designer', 'fashion', 'luxury'],
        category: 'Fashion',
        endTime: DateTime.now().add(const Duration(hours: 8)),
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        createdBy: 'seller3',
        status: AuctionStatus.active,
      ),
      AuctionModel(
        id: '4',
        title: 'Retro Gaming Console',
        description:
            'Original Nintendo Entertainment System (NES) with 10 classic games. Fully functional, great nostalgic piece for collectors.',
        imageUrls: [
          'https://images.unsplash.com/photo-1550745165-9bc0b252726f?w=800',
        ],
        startingPrice: 150.0,
        highestBid: 180.0,
        highestBidUser: 'David L.',
        bidCount: 15,
        keywords: ['nintendo', 'nes', 'gaming', 'console', 'retro', 'vintage'],
        category: 'Electronics',
        endTime: DateTime.now().add(const Duration(hours: 24)),
        createdAt: DateTime.now().subtract(const Duration(days: 4)),
        createdBy: 'seller4',
        status: AuctionStatus.active,
      ),
      AuctionModel(
        id: '5',
        title: 'Vintage Vinyl Records',
        description:
            'Collection of 50 classic rock vinyl records from the 70s and 80s. Includes Beatles, Pink Floyd, Led Zeppelin and more.',
        imageUrls: [
          'https://images.unsplash.com/photo-1603048588665-791ca8aea617?w=800',
        ],
        startingPrice: 200.0,
        highestBid: 280.0,
        highestBidUser: 'Chris B.',
        bidCount: 9,
        keywords: ['vinyl', 'records', 'music', 'beatles', 'vintage', 'rock'],
        category: 'Art',
        endTime: DateTime.now().add(const Duration(hours: 18)),
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        createdBy: 'seller5',
        status: AuctionStatus.active,
      ),
      AuctionModel(
        id: '6',
        title: 'Modern Art Print',
        description:
            'Signed limited edition print by contemporary artist. Only 100 prints made. Comes with certificate of authenticity.',
        imageUrls: [
          'https://images.unsplash.com/photo-1561214115-f2f134cc4912?w=800',
        ],
        startingPrice: 350.0,
        highestBid: 420.0,
        highestBidUser: 'Anna K.',
        bidCount: 4,
        keywords: ['art', 'print', 'modern', 'signed', 'limited edition'],
        category: 'Art',
        endTime: DateTime.now().add(const Duration(hours: 36)),
        createdAt: DateTime.now().subtract(const Duration(days: 6)),
        createdBy: 'seller6',
        status: AuctionStatus.active,
      ),
    ];

    // Add sample bids
    _bids['1'] = [
      Bid(
        id: 'bid1',
        auctionId: '1',
        userId: 'John D.',
        bidAmount: 320.0,
        timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
      ),
      Bid(
        id: 'bid2',
        auctionId: '1',
        userId: 'Sarah M.',
        bidAmount: 280.0,
        timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      ),
    ];

    _bids['2'] = [
      Bid(
        id: 'bid3',
        auctionId: '2',
        userId: 'Mike R.',
        bidAmount: 5500.0,
        timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
      ),
    ];

    _auctionsController.add(_auctions);
  }

  Stream<List<AuctionModel>> streamAuctions() {
    if (_auctions.isEmpty) initialize();
    return _auctionsController.stream;
  }

  Stream<List<AuctionModel>> searchAuctions({
    String query = '',
    String? category,
  }) {
    if (_auctions.isEmpty) initialize();

    var filteredAuctions = _auctions;

    // Filter by category
    if (category != null && category.isNotEmpty && category != 'All') {
      filteredAuctions = filteredAuctions
          .where((a) => a.category.toLowerCase() == category.toLowerCase())
          .toList();
    }

    // Filter by search query (title, description)
    if (query.isNotEmpty) {
      final searchLower = query.toLowerCase();
      filteredAuctions = filteredAuctions.where((a) {
        return a.title.toLowerCase().contains(searchLower) ||
            a.description.toLowerCase().contains(searchLower);
      }).toList();
    }

    return Stream.value(filteredAuctions);
  }

  Stream<List<Bid>> streamBidsForAuction(String auctionId) {
    if (!_bidControllers.containsKey(auctionId)) {
      _bidControllers[auctionId] = StreamController<List<Bid>>.broadcast();
      final bids = _bids[auctionId] ?? [];
      _bidControllers[auctionId]!.add(bids);
    }
    return _bidControllers[auctionId]!.stream;
  }

  Future<void> createAuction(Map<String, dynamic> payload) async {
    final auction = AuctionModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: payload['title'] as String,
      description: payload['description'] as String,
      imageUrls: (payload['imageUrls'] as List<String>?) ?? [],
      startingPrice: (payload['startingPrice'] as num).toDouble(),
      highestBid: (payload['startingPrice'] as num).toDouble(),
      category: (payload['category'] as String?) ?? 'Other',
      keywords: (payload['keywords'] as List<String>?) ?? [],
      endTime: payload['endTime'] as DateTime,
      createdAt: DateTime.now(),
      createdBy: payload['createdBy'] as String,
      status: AuctionStatus.active,
    );
    _auctions.insert(0, auction);
    _auctionsController.add(_auctions);
  }

  Future<void> placeBid(String auctionId, Map<String, dynamic> payload) async {
    final bid = Bid(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      auctionId: auctionId,
      userId: payload['userId'] as String,
      bidAmount: (payload['amount'] as num).toDouble(),
      timestamp: DateTime.now(),
    );

    _bids.putIfAbsent(auctionId, () => []);
    _bids[auctionId]!.insert(0, bid);

    // Update auction's highest bid, bidCount, and highestBidUser
    final auctionIndex = _auctions.indexWhere((a) => a.id == auctionId);
    if (auctionIndex != -1) {
      final auction = _auctions[auctionIndex];
      if (bid.bidAmount > auction.highestBid) {
        _auctions[auctionIndex] = auction.copyWith(
          highestBid: bid.bidAmount,
          highestBidUser: bid.userId,
          bidCount: auction.bidCount + 1,
        );
        _auctionsController.add(_auctions);
      }
    }

    if (_bidControllers.containsKey(auctionId)) {
      _bidControllers[auctionId]!.add(_bids[auctionId]!);
    }
  }

  void dispose() {
    _auctionsController.close();
    for (final controller in _bidControllers.values) {
      controller.close();
    }
    _bidControllers.clear();
  }
}

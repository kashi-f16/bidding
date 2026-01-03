import 'package:cloud_firestore/cloud_firestore.dart';

class Watchlist {
  final String id;
  final String userId;
  final String auctionId;
  final DateTime addedAt;

  Watchlist({
    required this.id,
    required this.userId,
    required this.auctionId,
    required this.addedAt,
  });

  factory Watchlist.fromMap(Map<String, dynamic> data, String id) {
    return Watchlist(
      id: id,
      userId: data['userId'] ?? '',
      auctionId: data['auctionId'] ?? '',
      addedAt: (data['addedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'auctionId': auctionId,
    'addedAt': Timestamp.fromDate(addedAt),
  };
}

import 'package:cloud_firestore/cloud_firestore.dart';

class Bid {
  final String id;
  final String auctionId;
  final String userId;
  final double bidAmount;
  final DateTime timestamp;

  Bid({
    required this.id,
    required this.auctionId,
    required this.userId,
    required this.bidAmount,
    required this.timestamp,
  });

  factory Bid.fromJson(Map<String, dynamic> json) {
    final timestamp = json['timestamp'];
    DateTime dateTime;
    if (timestamp is Timestamp) {
      dateTime = timestamp.toDate();
    } else if (timestamp is DateTime) {
      dateTime = timestamp;
    } else {
      dateTime = DateTime.now();
    }

    return Bid(
      id: json['id'] as String? ?? '',
      auctionId: json['auctionId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      bidAmount: (json['bidAmount'] as num?)?.toDouble() ?? 0.0,
      timestamp: dateTime,
    );
  }

  factory Bid.fromMap(Map<String, dynamic> map, String id) {
    return Bid(
      id: id,
      auctionId: map['auctionId'] as String,
      userId: map['userId'] as String,
      bidAmount: (map['bidAmount'] as num).toDouble(),
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'auctionId': auctionId,
      'userId': userId,
      'bidAmount': bidAmount,
      'timestamp': timestamp,
    };
  }

  factory Bid.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Bid.fromJson({...data, 'id': doc.id});
  }

  Bid copyWith({
    String? id,
    String? auctionId,
    String? userId,
    double? bidAmount,
    DateTime? timestamp,
  }) {
    return Bid(
      id: id ?? this.id,
      auctionId: auctionId ?? this.auctionId,
      userId: userId ?? this.userId,
      bidAmount: bidAmount ?? this.bidAmount,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  double get amount => bidAmount;
}

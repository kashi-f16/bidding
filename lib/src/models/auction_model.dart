import 'package:cloud_firestore/cloud_firestore.dart';

enum AuctionStatus { active, ended, cancelled }

class AuctionModel {
  final String id;
  final String title;
  final String description;
  final List<String> imageUrls;
  final double startingPrice;
  final double highestBid;
  final String? highestBidUser;
  final int bidCount;
  final List<String> keywords;
  final String category;
  final DateTime endTime;
  final DateTime createdAt;
  final String createdBy;
  final AuctionStatus status;

  AuctionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrls,
    required this.startingPrice,
    required this.highestBid,
    this.highestBidUser,
    this.bidCount = 0,
    this.keywords = const [],
    required this.category,
    required this.endTime,
    required this.createdAt,
    required this.createdBy,
    required this.status,
  });

  factory AuctionModel.fromJson(Map<String, dynamic> json) {
    return AuctionModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      imageUrls: List<String>.from(json['imageUrls'] ?? []),
      startingPrice: (json['startingPrice'] as num).toDouble(),
      highestBid: (json['highestBid'] as num?)?.toDouble() ?? 0.0,
      highestBidUser: json['highestBidUser'] as String?,
      bidCount: (json['bidCount'] as num?)?.toInt() ?? 0,
      keywords: List<String>.from(json['keywords'] ?? []),
      category: json['category'] as String,
      endTime: (json['endTime'] as Timestamp).toDate(),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      createdBy: json['createdBy'] as String,
      status: AuctionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => AuctionStatus.active,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'imageUrls': imageUrls,
      'startingPrice': startingPrice,
      'highestBid': highestBid,
      'highestBidUser': highestBidUser,
      'bidCount': bidCount,
      'keywords': keywords,
      'category': category,
      'endTime': endTime,
      'createdAt': createdAt,
      'createdBy': createdBy,
      'status': status.name,
    };
  }

  factory AuctionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AuctionModel.fromJson({...data, 'id': doc.id});
  }

  AuctionModel copyWith({
    String? id,
    String? title,
    String? description,
    List<String>? imageUrls,
    double? startingPrice,
    double? highestBid,
    String? highestBidUser,
    int? bidCount,
    List<String>? keywords,
    String? category,
    DateTime? endTime,
    DateTime? createdAt,
    String? createdBy,
    AuctionStatus? status,
  }) {
    return AuctionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrls: imageUrls ?? this.imageUrls,
      startingPrice: startingPrice ?? this.startingPrice,
      highestBid: highestBid ?? this.highestBid,
      highestBidUser: highestBidUser ?? this.highestBidUser,
      bidCount: bidCount ?? this.bidCount,
      keywords: keywords ?? this.keywords,
      category: category ?? this.category,
      endTime: endTime ?? this.endTime,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      status: status ?? this.status,
    );
  }

  bool get isActive =>
      status == AuctionStatus.active && DateTime.now().isBefore(endTime);
  bool get isEnded =>
      status == AuctionStatus.ended || DateTime.now().isAfter(endTime);
  Duration get timeRemaining => endTime.difference(DateTime.now());
}

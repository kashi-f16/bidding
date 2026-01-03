import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  bidPlaced,
  auctionEnded,
  outbid,
  general,
  auctionWon,
  auctionLost,
  auctionEnding,
}

class NotificationModel {
  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String message;
  final String? auctionId;
  final String? auctionTitle;
  final double? amount;
  final bool seen;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    this.auctionId,
    this.auctionTitle,
    this.amount,
    this.seen = false,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      type: NotificationType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => NotificationType.general,
      ),
      title: json['title'] as String,
      message: json['message'] as String,
      auctionId: json['auctionId'] as String?,
      auctionTitle: json['auctionTitle'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      seen: json['seen'] as bool? ?? false,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'type': type.name,
      'title': title,
      'message': message,
      'auctionId': auctionId,
      'auctionTitle': auctionTitle,
      'amount': amount,
      'seen': seen,
      'createdAt': createdAt,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type.name,
      'title': title,
      'message': message,
      'auctionId': auctionId,
      'auctionTitle': auctionTitle,
      'amount': amount,
      'seen': seen,
      'createdAt': createdAt,
    };
  }

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel.fromJson({...data, 'id': doc.id});
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? message,
    bool? seen,
    DateTime? createdAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type,
      title: title,
      message: message ?? this.message,
      auctionId: auctionId,
      auctionTitle: auctionTitle,
      amount: amount,
      seen: seen ?? this.seen,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map, String id) {
    return NotificationModel(
      id: id,
      userId: map['userId'] as String,
      type: NotificationType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => NotificationType.general,
      ),
      title: map['title'] as String,
      message: map['message'] as String,
      auctionId: map['auctionId'] as String?,
      auctionTitle: map['auctionTitle'] as String?,
      amount: (map['amount'] as num?)?.toDouble(),
      seen: map['seen'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
}

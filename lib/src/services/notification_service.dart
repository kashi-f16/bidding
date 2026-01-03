import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/notification_model.dart';
import '../dev/dev_flags.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationService {
  FirebaseFirestore? _db;

  void _ensureDb() {
    if (!kUseSampleData && _db == null) {
      _db = FirebaseFirestore.instance;
    }
  }

  /// Stream notifications for a user
  Stream<List<NotificationModel>> streamUserNotifications(String userId) {
    if (kUseSampleData) {
      return Stream.value([]);
    }
    _ensureDb();
    if (_db == null) {
      throw Exception('Firebase not initialized');
    }

    return _db!
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .limit(50)
        .snapshots()
        .map((snap) {
          final notifications = snap.docs
              .map((d) => NotificationModel.fromMap(d.data(), d.id))
              .toList();
          // Sort on client side to avoid Firestore index requirement
          notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return notifications;
        });
  }

  /// Get unread notification count
  Stream<int> streamUnreadCount(String userId) {
    if (kUseSampleData) {
      return Stream.value(0);
    }
    _ensureDb();
    if (_db == null) {
      throw Exception('Firebase not initialized');
    }

    return _db!
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('seen', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  /// Create a notification
  Future<void> createNotification(NotificationModel notification) async {
    if (kUseSampleData) {
      return;
    }
    _ensureDb();
    if (_db == null) {
      throw Exception('Firebase not initialized');
    }

    await _db!.collection('notifications').add(notification.toMap());
  }

  /// Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    if (kUseSampleData) {
      return;
    }
    _ensureDb();
    if (_db == null) {
      throw Exception('Firebase not initialized');
    }

    await _db!.collection('notifications').doc(notificationId).update({
      'seen': true,
    });
  }

  /// Mark all notifications as read for a user
  Future<void> markAllAsRead(String userId) async {
    if (kUseSampleData) {
      return;
    }
    _ensureDb();
    if (_db == null) {
      throw Exception('Firebase not initialized');
    }

    final batch = _db!.batch();
    final unreadDocs = await _db!
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('seen', isEqualTo: false)
        .get();

    for (final doc in unreadDocs.docs) {
      batch.update(doc.reference, {'seen': true});
    }

    await batch.commit();
  }

  /// Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    if (kUseSampleData) {
      return;
    }
    _ensureDb();
    if (_db == null) {
      throw Exception('Firebase not initialized');
    }

    await _db!.collection('notifications').doc(notificationId).delete();
  }

  /// Notify previous highest bidder they've been outbid
  Future<void> notifyOutbid({
    required String userId,
    required String auctionId,
    required String auctionTitle,
    required double newBidAmount,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.outbid,
      title: 'You\'ve been outbid!',
      message:
          'Someone placed a higher bid of \$${newBidAmount.toStringAsFixed(2)} on "$auctionTitle"',
      auctionId: auctionId,
      auctionTitle: auctionTitle,
      amount: newBidAmount,
      createdAt: DateTime.now(),
    );

    await createNotification(notification);
  }

  /// Notify auction winner
  Future<void> notifyAuctionWon({
    required String userId,
    required String auctionId,
    required String auctionTitle,
    required double winningBid,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.auctionWon,
      title: 'Congratulations! You won!',
      message:
          'You won the auction for "$auctionTitle" with a bid of \$${winningBid.toStringAsFixed(2)}',
      auctionId: auctionId,
      auctionTitle: auctionTitle,
      amount: winningBid,
      createdAt: DateTime.now(),
    );

    await createNotification(notification);
  }

  /// Notify auction loser
  Future<void> notifyAuctionLost({
    required String userId,
    required String auctionId,
    required String auctionTitle,
    required double winningBid,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.auctionLost,
      title: 'Auction Ended',
      message:
          'The auction for "$auctionTitle" has ended. The winning bid was \$${winningBid.toStringAsFixed(2)}',
      auctionId: auctionId,
      auctionTitle: auctionTitle,
      amount: winningBid,
      createdAt: DateTime.now(),
    );

    await createNotification(notification);
  }

  /// Notify auction ending soon
  Future<void> notifyAuctionEnding({
    required String userId,
    required String auctionId,
    required String auctionTitle,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.auctionEnding,
      title: 'Auction Ending Soon!',
      message: 'The auction for "$auctionTitle" is ending in 1 hour!',
      auctionId: auctionId,
      auctionTitle: auctionTitle,
      createdAt: DateTime.now(),
    );

    await createNotification(notification);
  }

  /// Notify user their bid was placed successfully
  Future<void> notifyBidPlaced({
    required String userId,
    required String auctionId,
    required String auctionTitle,
    required double bidAmount,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.bidPlaced,
      title: 'Bid Placed Successfully!',
      message:
          'Your bid of \$${bidAmount.toStringAsFixed(2)} on "$auctionTitle" was placed successfully.',
      auctionId: auctionId,
      auctionTitle: auctionTitle,
      amount: bidAmount,
      createdAt: DateTime.now(),
    );

    await createNotification(notification);
  }
}

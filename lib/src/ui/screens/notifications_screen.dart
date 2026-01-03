import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/notification_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../models/notification_model.dart';
import '../theme/app_theme.dart';
import 'auction_detail_screen.dart';

String _timeAgo(DateTime dateTime) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (difference.inDays > 365) {
    return '${(difference.inDays / 365).floor()}y ago';
  } else if (difference.inDays > 30) {
    return '${(difference.inDays / 30).floor()}mo ago';
  } else if (difference.inDays > 0) {
    return '${difference.inDays}d ago';
  } else if (difference.inHours > 0) {
    return '${difference.inHours}h ago';
  } else if (difference.inMinutes > 0) {
    return '${difference.inMinutes}m ago';
  } else {
    return 'just now';
  }
}

final userNotificationsProvider =
    StreamProvider.autoDispose<List<NotificationModel>>((ref) {
      final authService = ref.watch(authServiceProvider);
      final notificationService = ref.watch(notificationServiceProvider);
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        return Stream.value([]);
      }

      return notificationService.streamUserNotifications(userId);
    });

final unreadCountProvider = StreamProvider.autoDispose<int>((ref) {
  final authService = ref.watch(authServiceProvider);
  final notificationService = ref.watch(notificationServiceProvider);
  final userId = authService.currentUser?.uid;

  if (userId == null) {
    return Stream.value(0);
  }

  return notificationService.streamUnreadCount(userId);
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(userNotificationsProvider);
    final notificationService = ref.watch(notificationServiceProvider);
    final userId = ref.watch(authServiceProvider).currentUser?.uid;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(AppTheme.space16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                border: Border(bottom: BorderSide(color: AppTheme.divider)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_rounded,
                    color: AppTheme.primary,
                    size: 28,
                  ),
                  SizedBox(width: AppTheme.space12),
                  Text('Notifications', style: AppTheme.headlineMedium),
                  const Spacer(),
                  if (userId != null)
                    TextButton.icon(
                      onPressed: () async {
                        await notificationService.markAllAsRead(userId);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('All marked as read'),
                              backgroundColor: AppTheme.success,
                            ),
                          );
                        }
                      },
                      icon: Icon(Icons.done_all, size: 18),
                      label: const Text('Mark all read'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                      ),
                    ),
                ],
              ),
            ),

            // Notifications List
            Expanded(
              child: notificationsAsync.when(
                loading: () => Center(
                  child: CircularProgressIndicator(color: AppTheme.primary),
                ),
                error: (err, stack) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: AppTheme.error,
                      ),
                      SizedBox(height: AppTheme.space16),
                      Text(
                        'Error loading notifications',
                        style: AppTheme.titleLarge,
                      ),
                      SizedBox(height: AppTheme.space8),
                      Text(
                        err.toString(),
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                data: (notifications) {
                  if (notifications.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 64,
                            color: AppTheme.textMuted,
                          ),
                          SizedBox(height: AppTheme.space16),
                          Text(
                            'No notifications yet',
                            style: AppTheme.titleLarge.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          SizedBox(height: AppTheme.space8),
                          Text(
                            'We\'ll notify you about bids and auctions',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.all(AppTheme.space12),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      return _NotificationCard(
                        notification: notification,
                        onTap: () async {
                          if (!notification.seen) {
                            await notificationService.markAsRead(
                              notification.id,
                            );
                          }

                          if (notification.auctionId != null &&
                              context.mounted) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AuctionDetailScreen(
                                  auctionId: notification.auctionId!,
                                ),
                              ),
                            );
                          }
                        },
                        onDismiss: () async {
                          await notificationService.deleteNotification(
                            notification.id,
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onDismiss,
  });

  IconData _getIcon() {
    switch (notification.type) {
      case NotificationType.outbid:
        return Icons.trending_down_rounded;
      case NotificationType.auctionWon:
        return Icons.emoji_events_rounded;
      case NotificationType.auctionLost:
        return Icons.cancel_rounded;
      case NotificationType.auctionEnding:
        return Icons.timer_rounded;
      case NotificationType.bidPlaced:
        return Icons.gavel_rounded;
      case NotificationType.auctionEnded:
        return Icons.event_available_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _getColor() {
    switch (notification.type) {
      case NotificationType.outbid:
        return AppTheme.warning;
      case NotificationType.auctionWon:
        return AppTheme.success;
      case NotificationType.auctionLost:
        return AppTheme.error;
      case NotificationType.auctionEnding:
        return AppTheme.warning;
      case NotificationType.bidPlaced:
        return AppTheme.info;
      case NotificationType.auctionEnded:
        return AppTheme.textMuted;
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss(),
      background: Container(
        margin: EdgeInsets.symmetric(
          vertical: AppTheme.space4,
          horizontal: AppTheme.space8,
        ),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        ),
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: AppTheme.space16),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: Container(
        margin: EdgeInsets.symmetric(
          vertical: AppTheme.space4,
          horizontal: AppTheme.space8,
        ),
        decoration: BoxDecoration(
          color: notification.seen
              ? AppTheme.surface
              : AppTheme.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          border: Border.all(
            color: notification.seen
                ? AppTheme.border
                : AppTheme.primary.withValues(alpha: 0.2),
          ),
          boxShadow: notification.seen ? null : AppTheme.shadowSmall,
        ),
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppTheme.space16,
            vertical: AppTheme.space8,
          ),
          leading: Container(
            padding: EdgeInsets.all(AppTheme.space8),
            decoration: BoxDecoration(
              color: _getColor().withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Icon(_getIcon(), color: _getColor(), size: 24),
          ),
          title: Text(
            notification.title,
            style: AppTheme.titleSmall.copyWith(
              fontWeight: notification.seen ? FontWeight.w500 : FontWeight.w700,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: AppTheme.space4),
              Text(
                notification.message,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              SizedBox(height: AppTheme.space8),
              Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 12,
                    color: AppTheme.textMuted,
                  ),
                  SizedBox(width: AppTheme.space4),
                  Text(
                    _timeAgo(notification.createdAt),
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          trailing: notification.seen
              ? null
              : Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
          onTap: onTap,
        ),
      ),
    );
  }
}

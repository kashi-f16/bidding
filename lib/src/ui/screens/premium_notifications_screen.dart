import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/notification_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../models/notification_model.dart';
import '../theme/premium_theme.dart';
import '../widgets/premium_animations.dart';
import '../widgets/premium_shimmer.dart';
import '../widgets/premium_empty_state.dart';
import '../widgets/premium_dialogs.dart';
import 'premium_auction_detail_screen.dart';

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

class PremiumNotificationsScreen extends ConsumerWidget {
  const PremiumNotificationsScreen({super.key});

  IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.outbid:
        return Icons.trending_up_rounded;
      case NotificationType.auctionWon:
        return Icons.emoji_events_rounded;
      case NotificationType.auctionLost:
        return Icons.info_outline_rounded;
      case NotificationType.auctionEnding:
        return Icons.access_time_rounded;
      case NotificationType.bidPlaced:
        return Icons.gavel_rounded;
      case NotificationType.auctionEnded:
        return Icons.event_available_rounded;
      case NotificationType.general:
        return Icons.notifications_rounded;
    }
  }

  Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.outbid:
        return const Color(0xFFFF9800);
      case NotificationType.auctionWon:
        return const Color(0xFF4CAF50);
      case NotificationType.auctionLost:
        return const Color(0xFF9E9E9E);
      case NotificationType.auctionEnding:
        return PremiumTheme.primary;
      case NotificationType.bidPlaced:
        return PremiumTheme.primary;
      case NotificationType.auctionEnded:
        return const Color(0xFF757575);
      case NotificationType.general:
        return const Color(0xFF2196F3);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(userNotificationsProvider);
    final notificationService = ref.watch(notificationServiceProvider);
    final userId = ref.watch(authServiceProvider).currentUser?.uid;
    final unreadCountAsync = ref.watch(unreadCountProvider);

    return Scaffold(
      backgroundColor: PremiumTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Premium Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: PremiumTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: PremiumTheme.primary.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.notifications_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Notifications',
                          style: PremiumTheme.getTextTheme().titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        unreadCountAsync.when(
                          data: (count) => count > 0
                              ? Text(
                                  '$count unread',
                                  style: TextStyle(
                                    color: PremiumTheme.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              : Text(
                                  'All caught up',
                                  style: TextStyle(
                                    color: PremiumTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                  if (userId != null)
                    BouncyTap(
                      onTap: () async {
                        await notificationService.markAllAsRead(userId);
                        if (context.mounted) {
                          PremiumSnackbar.show(
                            context,
                            message: 'All marked as read',
                            type: PremiumSnackbarType.success,
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: PremiumTheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.done_all_rounded,
                          color: PremiumTheme.primary,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Notifications List
            Expanded(
              child: notificationsAsync.when(
                data: (notifications) {
                  if (notifications.isEmpty) {
                    return const Center(
                      child: PremiumEmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: 'No Notifications',
                        message:
                            'You\'re all caught up! Check back later for updates.',
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(userNotificationsProvider);
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        final notification = notifications[index];
                        return StaggeredFadeIn(
                          index: index,
                          delay: const Duration(milliseconds: 50),
                          child: _NotificationCard(
                            notification: notification,
                            icon: _getNotificationIcon(notification.type),
                            color: _getNotificationColor(notification.type),
                            onTap: () {
                              if (notification.auctionId != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PremiumAuctionDetailScreen(
                                      auctionId: notification.auctionId!,
                                    ),
                                  ),
                                );
                              }
                              if (!notification.seen && userId != null) {
                                notificationService.markAsRead(notification.id);
                              }
                            },
                            onDismiss: () async {
                              if (userId != null) {
                                await notificationService.deleteNotification(
                                  notification.id,
                                );
                              }
                            },
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: 6,
                  itemBuilder: (context, index) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: const ShimmerBox(
                        width: double.infinity,
                        height: 80,
                      ),
                    );
                  },
                ),
                error: (error, _) => Center(
                  child: PremiumErrorState(
                    message: 'Failed to load notifications',
                    onRetry: () => ref.invalidate(userNotificationsProvider),
                  ),
                ),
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
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _NotificationCard({
    required this.notification,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss(),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
      ),
      child: BouncyTap(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: notification.seen
                  ? Colors.transparent
                  : color.withOpacity(0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: notification.seen
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                              color: PremiumTheme.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          _timeAgo(notification.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: PremiumTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      style: TextStyle(
                        fontSize: 13,
                        color: PremiumTheme.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (!notification.seen) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

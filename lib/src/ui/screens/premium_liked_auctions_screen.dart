import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/auction_model.dart';
import '../../services/watchlist_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../utils/helpers.dart';
import '../theme/premium_theme.dart';
import '../widgets/premium_animations.dart';
import '../widgets/premium_shimmer.dart';
import 'premium_auction_detail_screen.dart';

/// Premium Liked/Favorite Auctions Screen
class PremiumLikedAuctionsScreen extends ConsumerWidget {
  const PremiumLikedAuctionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authServiceProvider);
    final userId = authService.currentUser?.uid;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Liked Auctions')),
        body: const Center(child: Text('Please login to view liked auctions')),
      );
    }

    final watchlistAsync = ref.watch(
      watchlistWithAuctionsStreamProvider(userId),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Liked Auctions',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PremiumTheme.primaryGradient),
        ),
      ),
      body: watchlistAsync.when(
        data: (auctions) {
          if (auctions.isEmpty) {
            return _EmptyWatchlist();
          }
          return _WatchlistContent(auctions: auctions, userId: userId);
        },
        loading: () => _WatchlistLoading(),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'Failed to load liked auctions',
                style: TextStyle(fontSize: 18, color: Colors.grey[600]),
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: TextStyle(fontSize: 14, color: Colors.grey[400]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WatchlistContent extends ConsumerWidget {
  final List<AuctionModel> auctions;
  final String userId;

  const _WatchlistContent({required this.auctions, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;

    // Responsive columns
    int crossAxisCount;
    double childAspectRatio;

    if (size.width > 900) {
      // Desktop: 4 columns
      crossAxisCount = 4;
      childAspectRatio = 0.75;
    } else if (size.width > 600) {
      // Tablet: 3 columns
      crossAxisCount = 3;
      childAspectRatio = 0.70;
    } else {
      // Mobile: 2 columns
      crossAxisCount = 2;
      childAspectRatio = 0.68;
    }

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Icon(Icons.favorite, color: PremiumTheme.error, size: 24),
                const SizedBox(width: 8),
                Text(
                  '${auctions.length} ${auctions.length == 1 ? 'Item' : 'Items'}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: childAspectRatio,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final auction = auctions[index];
              return SlideInAnimation(
                delay: Duration(milliseconds: 50 * index),
                child: _LikedAuctionCard(auction: auction, userId: userId),
              );
            }, childCount: auctions.length),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
      ],
    );
  }
}

class _LikedAuctionCard extends ConsumerWidget {
  final AuctionModel auction;
  final String userId;

  const _LikedAuctionCard({required this.auction, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final timeRemaining = Helpers.getTimeRemaining(auction.endTime);
    final isActive = Helpers.isAuctionActive(auction.endTime);

    return BouncyTap(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PremiumAuctionDetailScreen(auctionId: auction.id),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: PremiumTheme.shadowPremiumCard,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Section
            Expanded(
              flex: 6,
              child: Stack(
                children: [
                  // Image
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                      child: CachedNetworkImage(
                        imageUrl: auction.imageUrls.isNotEmpty
                            ? auction.imageUrls[0]
                            : '',
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        placeholder: (_, __) => Container(
                          color: Colors.grey[300],
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.image, size: 48),
                        ),
                      ),
                    ),
                  ),

                  // Status Badge
                  if (!isActive)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'ENDED',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),

                  // Remove Button
                  Positioned(
                    top: 8,
                    right: 8,
                    child: BouncyTap(
                      onTap: () => _removeFromWatchlist(context, ref),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: PremiumTheme.error,
                          shape: BoxShape.circle,
                          boxShadow: PremiumTheme.shadowSmall,
                        ),
                        child: const Icon(
                          Icons.favorite,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content Section
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Title
                    Flexible(
                      child: Text(
                        auction.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Spacer(),

                    // Current Bid
                    Text(
                      '\$${auction.highestBid > 0 ? auction.highestBid.toStringAsFixed(0) : auction.startingPrice.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: PremiumTheme.primary,
                      ),
                    ),

                    // Time Remaining
                    if (isActive) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.timer, size: 14, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              timeRemaining,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _removeFromWatchlist(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove from Liked?'),
        content: const Text(
          'Are you sure you want to remove this auction from your liked items?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: PremiumTheme.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final service = ref.read(watchlistServiceProvider);
        await service.removeFromWatchlist(
          userId: userId,
          auctionId: auction.id,
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Removed from liked auctions'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to remove: $e'),
              backgroundColor: PremiumTheme.error,
            ),
          );
        }
      }
    }
  }
}

class _EmptyWatchlist extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No Liked Auctions',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start adding auctions to your favorites',
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}

class _WatchlistLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    int crossAxisCount;
    if (size.width > 900) {
      crossAxisCount = 4;
    } else if (size.width > 600) {
      crossAxisCount = 3;
    } else {
      crossAxisCount = 2;
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: 0.7,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: 6,
      itemBuilder: (context, index) => const ShimmerAuctionCard(),
    );
  }
}

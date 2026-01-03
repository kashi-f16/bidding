import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/bid_model.dart';
import '../../models/auction_model.dart';
import '../../services/bid_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../utils/helpers.dart';
import '../theme/premium_theme.dart';
import '../widgets/premium_animations.dart';
import '../widgets/premium_shimmer.dart';
import 'premium_auction_detail_screen.dart';

/// Premium Bid History Screen with Active/Ended separation and Delete
class PremiumBidHistoryScreen extends ConsumerStatefulWidget {
  const PremiumBidHistoryScreen({super.key});

  @override
  ConsumerState<PremiumBidHistoryScreen> createState() =>
      _PremiumBidHistoryScreenState();
}

class _PremiumBidHistoryScreenState
    extends ConsumerState<PremiumBidHistoryScreen> {
  String _sortBy = 'newest'; // 'newest' or 'oldest'
  String _filter = 'all'; // 'all', 'active', 'ended'

  @override
  Widget build(BuildContext context) {
    final authService = ref.watch(authServiceProvider);
    final userId = authService.currentUser?.uid;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Bids')),
        body: const Center(child: Text('Please login to view your bids')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Bids',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: PremiumTheme.primaryGradient),
        ),
      ),
      body: Column(
        children: [
          // Filter and Sort Controls
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Filter Chips
                Row(
                  children: [
                    const Text(
                      'Filter:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterChip(
                              label: 'All',
                              isSelected: _filter == 'all',
                              onTap: () => setState(() => _filter = 'all'),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Active',
                              isSelected: _filter == 'active',
                              onTap: () => setState(() => _filter = 'active'),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Ended',
                              isSelected: _filter == 'ended',
                              onTap: () => setState(() => _filter = 'ended'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Sort Buttons
                Row(
                  children: [
                    const Text(
                      'Sort:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        children: [
                          _SortButton(
                            label: 'Newest',
                            icon: Icons.arrow_downward,
                            isSelected: _sortBy == 'newest',
                            onTap: () => setState(() => _sortBy = 'newest'),
                          ),
                          const SizedBox(width: 8),
                          _SortButton(
                            label: 'Oldest',
                            icon: Icons.arrow_upward,
                            isSelected: _sortBy == 'oldest',
                            onTap: () => setState(() => _sortBy = 'oldest'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bids List
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: BidService().getUserBidsWithAuctions(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _BidsLoading();
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to load bids',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final allBids = snapshot.data ?? [];
                if (allBids.isEmpty) {
                  return _EmptyBids();
                }

                // Filter bids
                List<Map<String, dynamic>> filteredBids = allBids;
                if (_filter == 'active') {
                  filteredBids = allBids.where((item) {
                    final auction = item['auction'] as AuctionModel;
                    return Helpers.isAuctionActive(auction.endTime);
                  }).toList();
                } else if (_filter == 'ended') {
                  filteredBids = allBids.where((item) {
                    final auction = item['auction'] as AuctionModel;
                    return !Helpers.isAuctionActive(auction.endTime);
                  }).toList();
                }

                // Sort bids
                filteredBids.sort((a, b) {
                  final bidA = a['bid'] as Bid;
                  final bidB = b['bid'] as Bid;
                  if (_sortBy == 'newest') {
                    return bidB.timestamp.compareTo(bidA.timestamp);
                  } else {
                    return bidA.timestamp.compareTo(bidB.timestamp);
                  }
                });

                if (filteredBids.isEmpty) {
                  return Center(
                    child: Text(
                      'No ${_filter == 'all' ? '' : _filter} bids found',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                  );
                }

                return _BidsList(bids: filteredBids, userId: userId);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BidsList extends ConsumerWidget {
  final List<Map<String, dynamic>> bids;
  final String userId;

  const _BidsList({required this.bids, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;

    // Responsive columns
    int crossAxisCount;
    if (size.width > 900) {
      crossAxisCount = 3;
    } else if (size.width > 600) {
      crossAxisCount = 2;
    } else {
      crossAxisCount = 1;
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: crossAxisCount == 1 ? 2.5 : 1.1,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: bids.length,
      itemBuilder: (context, index) {
        final bid = bids[index]['bid'] as Bid;
        final auction = bids[index]['auction'] as AuctionModel;
        return SlideInAnimation(
          delay: Duration(milliseconds: 50 * index),
          child: _BidCard(bid: bid, auction: auction, userId: userId),
        );
      },
    );
  }
}

class _BidCard extends ConsumerWidget {
  final Bid bid;
  final AuctionModel auction;
  final String userId;

  const _BidCard({
    required this.bid,
    required this.auction,
    required this.userId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isActive = Helpers.isAuctionActive(auction.endTime);
    final timeRemaining = Helpers.getTimeRemaining(auction.endTime);
    final isWinning = auction.highestBid == bid.bidAmount;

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
          border: isWinning && isActive
              ? Border.all(color: PremiumTheme.primary, width: 2)
              : null,
          boxShadow: PremiumTheme.shadowPremiumCard,
        ),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
              child: CachedNetworkImage(
                imageUrl: auction.imageUrls.isNotEmpty
                    ? auction.imageUrls[0]
                    : '',
                width: 120,
                height: double.infinity,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  width: 120,
                  color: Colors.grey[300],
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, __, ___) => Container(
                  width: 120,
                  color: Colors.grey[300],
                  child: const Icon(Icons.image, size: 48),
                ),
              ),
            ),

            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Title and Status
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auction.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (isWinning && isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: PremiumTheme.primaryGradient,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'WINNING',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        else if (!isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'ENDED',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Bid info and actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your Bid',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                '\$${bid.bidAmount.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: PremiumTheme.primary,
                                ),
                              ),
                              if (isActive)
                                Text(
                                  timeRemaining,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        // Delete button
                        IconButton(
                          onPressed: () => _deleteBid(context, ref),
                          icon: const Icon(Icons.delete_outline),
                          color: PremiumTheme.error,
                          tooltip: 'Delete bid',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteBid(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Bid?'),
        content: const Text(
          'Are you sure you want to delete this bid? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: PremiumTheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await BidService().deleteBid(bid.id);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bid deleted successfully'),
              duration: Duration(seconds: 2),
            ),
          );
          // Refresh the screen
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const PremiumBidHistoryScreen()),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete bid: $e'),
              backgroundColor: PremiumTheme.error,
            ),
          );
        }
      }
    }
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected ? PremiumTheme.primaryGradient : null,
          color: isSelected ? null : Colors.grey[200],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[700],
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SortButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected ? PremiumTheme.accentGradient : null,
            color: isSelected ? null : Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey[700],
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBids extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.gavel, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No Bids Yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start bidding on auctions to see them here',
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}

class _BidsLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: const ShimmerAuctionCard(),
      ),
    );
  }
}

import 'package:flutter/material.dart' hide ErrorWidget;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';

import '../../providers/auction_provider.dart';
import '../../providers/bid_provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../services/firestore_service.dart';
import '../../models/auction_model.dart';
import '../widgets/bid_card_widget.dart';
import '../widgets/custom_buttons.dart' as custom;
import '../widgets/common_widgets.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/snackbar_helper.dart';

class AuctionDetailScreen extends ConsumerStatefulWidget {
  final String auctionId;

  const AuctionDetailScreen({super.key, required this.auctionId});

  @override
  ConsumerState<AuctionDetailScreen> createState() =>
      _AuctionDetailScreenState();
}

class _AuctionDetailScreenState extends ConsumerState<AuctionDetailScreen> {
  final _bidController = TextEditingController();
  int _currentImageIndex = 0;
  Timer? _timer;
  String? _timeRemaining;
  bool _isPlacingBid = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _bidController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    // Only update timer once per minute to reduce rebuilds
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _placeBid(AuctionModel auction) async {
    if (_bidController.text.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Bid Amount Required'),
          content: const Text('Please enter a bid amount to continue.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final bidAmount = double.tryParse(_bidController.text);
    if (bidAmount == null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Invalid Bid Amount'),
          content: const Text(
            'Please enter a valid number for your bid amount.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    if (bidAmount <= auction.highestBid) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Bid Too Low'),
          content: Text(
            'Your bid must be higher than the current bid of ${Helpers.formatCurrency(auction.highestBid)}.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final currentUser = ref.read(authServiceProvider).currentUser;
    if (currentUser == null) {
      SnackbarHelper.showError(context, 'You must be logged in to bid');
      return;
    }

    if (currentUser.uid == auction.createdBy) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cannot Bid'),
          content: const Text('You cannot bid on your own auction.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isPlacingBid = true);

    try {
      final firestoreService = FirestoreService();
      await firestoreService.placeBid(widget.auctionId, {
        'userId': currentUser.uid,
        'amount': bidAmount,
        'timestamp': DateTime.now(),
      });

      if (mounted) {
        _bidController.clear();
        SnackbarHelper.showSuccess(context, 'Bid placed successfully!');
        FocusScope.of(context).unfocus();
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to place bid: $e');
      }
    } finally {
      if (mounted) setState(() => _isPlacingBid = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final auctionsAsync = ref.watch(auctionsStreamProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: auctionsAsync.when(
        data: (auctions) {
          final auction = auctions.firstWhere(
            (a) => a.id == widget.auctionId,
            orElse: () => throw Exception('Auction not found'),
          );

          final isActive =
              auction.status == AuctionStatus.active &&
              auction.endTime.isAfter(DateTime.now());
          _timeRemaining = Helpers.getTimeRemaining(auction.endTime);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // App Bar with Images
              SliverAppBar(
                expandedHeight: size.height * 0.35,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: auction.imageUrls.isNotEmpty
                      ? Stack(
                          children: [
                            CarouselSlider(
                              options: CarouselOptions(
                                height: size.height * 0.35,
                                viewportFraction: 1.0,
                                autoPlay: auction.imageUrls.length > 1,
                                autoPlayInterval: const Duration(seconds: 4),
                                onPageChanged: (index, reason) {
                                  setState(() => _currentImageIndex = index);
                                },
                              ),
                              items: auction.imageUrls.map((url) {
                                return CachedNetworkImage(
                                  imageUrl: url,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  placeholder: (context, url) => Container(
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                        color: theme
                                            .colorScheme
                                            .surfaceContainerHighest,
                                        child: const Icon(Icons.error),
                                      ),
                                );
                              }).toList(),
                            ),
                            if (auction.imageUrls.length > 1)
                              Positioned(
                                bottom: 16,
                                left: 0,
                                right: 0,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: auction.imageUrls
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                        return Container(
                                          width: 8,
                                          height: 8,
                                          margin: EdgeInsets.symmetric(
                                            horizontal: AppConstants.spacing4,
                                          ),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color:
                                                _currentImageIndex == entry.key
                                                ? Colors.white
                                                : Colors.white.withOpacity(0.4),
                                          ),
                                        );
                                      })
                                      .toList(),
                                ),
                              ),
                          ],
                        )
                      : Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Icon(Icons.image, size: 64),
                        ),
                ),
              ),

              // Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(AppConstants.spacing20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status Badge
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.spacing12,
                          vertical: AppConstants.spacing8,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.green.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadius8,
                          ),
                        ),
                        child: Text(
                          isActive ? 'Active' : 'Ended',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: isActive ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(height: AppConstants.spacing16),

                      // Title
                      Text(
                        auction.title,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: AppConstants.spacing12),

                      // Category
                      Row(
                        children: [
                          Icon(
                            Icons.category_outlined,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                          SizedBox(width: AppConstants.spacing8),
                          Text(
                            auction.category,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppConstants.spacing16),

                      // Current Bid
                      Container(
                        padding: EdgeInsets.all(AppConstants.spacing16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withOpacity(
                            0.3,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadius12,
                          ),
                          border: Border.all(
                            color: theme.colorScheme.primary,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Current Bid',
                                  style: theme.textTheme.bodyMedium,
                                ),
                                SizedBox(height: AppConstants.spacing4),
                                Text(
                                  Helpers.formatCurrency(auction.highestBid),
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Bids', style: theme.textTheme.bodyMedium),
                                SizedBox(height: AppConstants.spacing4),
                                Text(
                                  '${auction.bidCount}',
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: AppConstants.spacing16),

                      // Time Remaining
                      if (isActive)
                        Container(
                          padding: EdgeInsets.all(AppConstants.spacing16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer
                                .withOpacity(0.3),
                            borderRadius: BorderRadius.circular(
                              AppConstants.borderRadius12,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                color: theme.colorScheme.secondary,
                              ),
                              SizedBox(width: AppConstants.spacing12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Time Remaining',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  SizedBox(height: AppConstants.spacing4),
                                  Text(
                                    _timeRemaining ?? '',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      SizedBox(height: AppConstants.spacing24),

                      // Description
                      Text(
                        'Description',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: AppConstants.spacing12),
                      Text(
                        auction.description,
                        style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                      ),
                      SizedBox(height: AppConstants.spacing24),

                      // Place Bid Section
                      if (isActive) ...[
                        Text(
                          'Place Your Bid',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: AppConstants.spacing12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _bidController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Bid Amount',
                                  hintText: 'Enter amount',
                                  prefixIcon: const Icon(Icons.attach_money),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppConstants.borderRadius12,
                                    ),
                                  ),
                                ),
                                enabled: !_isPlacingBid,
                              ),
                            ),
                            SizedBox(width: AppConstants.spacing12),
                            custom.PrimaryButton(
                              text: 'Bid',
                              onPressed: () => _placeBid(auction),
                              isLoading: _isPlacingBid,
                              icon: Icons.gavel,
                            ),
                          ],
                        ),
                        SizedBox(height: AppConstants.spacing24),
                      ],

                      // Bid History
                      Text(
                        'Bid History',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: AppConstants.spacing12),
                    ],
                  ),
                ),
              ),

              // Bids List
              _BidsList(auctionId: widget.auctionId),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: ErrorWidget(
            message: 'Failed to load auction: $error',
            onRetry: () => ref.invalidate(auctionsStreamProvider),
          ),
        ),
      ),
    );
  }
}

class _BidsList extends ConsumerWidget {
  final String auctionId;

  const _BidsList({required this.auctionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bidsAsync = ref.watch(bidsForAuctionProvider(auctionId));

    return bidsAsync.when(
      data: (bids) {
        if (bids.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(AppConstants.spacing20),
              child: EmptyStateWidget(
                icon: Icons.history,
                title: 'No Bids Yet',
                message: 'Be the first to place a bid!',
              ),
            ),
          );
        }

        return SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: AppConstants.spacing20),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final bid = bids[index];
              return BidCard(
                bid: bid,
                isHighest: index == 0,
                userName: 'Bidder ${bid.userId.substring(0, 6)}',
              );
            }, childCount: bids.length),
          ),
        );
      },
      loading: () => SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(AppConstants.spacing20),
          child: const LoadingWidget(message: 'Loading bids...'),
        ),
      ),
      error: (error, stack) => SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(AppConstants.spacing20),
          child: Text('Error loading bids: $error'),
        ),
      ),
    );
  }
}

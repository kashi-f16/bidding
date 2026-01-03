import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:carousel_slider/carousel_slider.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show File;

import '../../providers/auction_provider.dart';
import '../../providers/bid_provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../services/firestore_service.dart';
import '../../services/bid_service.dart';
import '../../models/auction_model.dart';
import '../widgets/bid_card_widget.dart';
import '../widgets/premium_components.dart';
import '../widgets/full_screen_image_viewer.dart';
import '../theme/premium_theme.dart';
import '../../utils/helpers.dart';
import '../../utils/snackbar_helper.dart';

class PremiumAuctionDetailScreen extends ConsumerStatefulWidget {
  final String auctionId;

  const PremiumAuctionDetailScreen({super.key, required this.auctionId});

  @override
  ConsumerState<PremiumAuctionDetailScreen> createState() =>
      _PremiumAuctionDetailScreenState();
}

class _PremiumAuctionDetailScreenState
    extends ConsumerState<PremiumAuctionDetailScreen>
    with SingleTickerProviderStateMixin {
  final _bidController = TextEditingController();
  int _currentImageIndex = 0;
  Timer? _timer;
  bool _isPlacingBid = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _bidController.dispose();
    _timer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _startTimer() {
    // Only update timer once per minute to reduce rebuilds
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  /// Build file image for mobile (avoid calling on Web)
  Widget _buildMobileFileImage(String imagePath) {
    final file = File(imagePath);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: PremiumTheme.surfaceDim,
            child: const Icon(Icons.error, size: 64),
          );
        },
      );
    } else {
      return Container(
        color: PremiumTheme.surfaceDim,
        child: const Icon(Icons.error, size: 64),
      );
    }
  }

  Widget _buildImage(
    String imagePath, {
    bool isTappable = false,
    List<String>? allImages,
    int? imageIndex,
  }) {
    Widget imageWidget;

    // Check if it's a base64 data URL
    if (imagePath.startsWith('data:image')) {
      final base64String = imagePath.split(',').last;
      final bytes = base64Decode(base64String);
      imageWidget = Image.memory(
        bytes,
        fit: BoxFit.contain,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: PremiumTheme.surfaceDim,
            child: const Center(
              child: Icon(Icons.image_not_supported_outlined, size: 64),
            ),
          );
        },
      );
    } else if (imagePath.startsWith('http://') ||
        imagePath.startsWith('https://') ||
        imagePath.contains('firebasestorage.googleapis.com') ||
        imagePath.contains('firebasestorage.app')) {
      // Network image from Firebase Storage or web URL
      imageWidget = Image.network(
        imagePath,
        fit: BoxFit.contain,
        width: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: PremiumTheme.surfaceDim,
            child: const Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: PremiumTheme.surfaceDim,
            child: const Icon(Icons.error, size: 64),
          );
        },
      );
    } else {
      // Local file for mobile
      if (kIsWeb) {
        // On Web, local files should have been converted to network or base64
        imageWidget = Container(
          color: PremiumTheme.surfaceDim,
          child: const Center(
            child: Icon(Icons.image_not_supported_outlined, size: 64),
          ),
        );
      } else {
        imageWidget = _buildMobileFileImage(imagePath);
      }
    }

    // Make image tappable to open full screen viewer
    if (isTappable && allImages != null && imageIndex != null) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FullScreenImageViewer(
                imageUrls: allImages,
                initialIndex: imageIndex,
              ),
            ),
          );
        },
        child: imageWidget,
      );
    }

    return imageWidget;
  }

  Future<void> _placeBid(AuctionModel auction) async {
    if (_bidController.text.isEmpty) {
      _showErrorDialog(
        'Bid Amount Required',
        'Please enter a bid amount to continue.',
      );
      return;
    }

    final bidAmount = double.tryParse(_bidController.text);
    if (bidAmount == null) {
      _showErrorDialog(
        'Invalid Bid',
        'Please enter a valid number for your bid amount.',
      );
      return;
    }

    if (bidAmount <= auction.highestBid) {
      _showErrorDialog(
        'Bid Too Low',
        'Your bid must be higher than ${Helpers.formatCurrency(auction.highestBid)}.',
      );
      return;
    }

    final currentUser = ref.read(authServiceProvider).currentUser;
    if (currentUser == null) {
      _showErrorDialog(
        'Login Required',
        'You must be logged in to place a bid.',
      );
      return;
    }

    if (currentUser.uid == auction.createdBy) {
      _showErrorDialog('Cannot Bid', 'You cannot bid on your own auction.');
      return;
    }

    setState(() => _isPlacingBid = true);

    try {
      print(
        '[BID DEBUG] Starting bid placement for auction: ${widget.auctionId}',
      );
      print('[BID DEBUG] User: ${currentUser.uid}, Amount: $bidAmount');
      print('[BID DEBUG] Current user email: ${currentUser.email}');

      // Check if user is authenticated with Firebase
      final authService = ref.read(authServiceProvider);
      final firebaseUser = authService.currentUser;
      print(
        '[BID DEBUG] Firebase user: ${firebaseUser?.uid}, Email: ${firebaseUser?.email}',
      );

      if (firebaseUser == null) {
        throw Exception('You are not logged in. Please log in and try again.');
      }

      final firestoreService = FirestoreService();

      // Show immediate feedback
      if (mounted) {
        SnackbarHelper.showInfo(context, 'Placing your bid...');
      }

      // Add timeout to the placeBid call itself
      await firestoreService
          .placeBid(widget.auctionId, {
            'userId': currentUser.uid,
            'amount': bidAmount,
          })
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () {
              throw Exception(
                'Request timed out. Please check your internet connection and try again.',
              );
            },
          );

      print('[BID DEBUG] Bid placed successfully');

      if (mounted) {
        _bidController.clear();
        SnackbarHelper.showSuccess(context, '🎉 Bid placed successfully!');
        FocusScope.of(context).unfocus();
        setState(() => _isPlacingBid = false);
      }
    } catch (e, stackTrace) {
      print('[BID ERROR] Failed to place bid: $e');
      print('[BID ERROR] Stack trace: $stackTrace');

      if (mounted) {
        setState(() => _isPlacingBid = false);

        // Extract user-friendly error message
        String errorMessage = e.toString().replaceFirst('Exception: ', '');
        if (errorMessage.contains('permission-denied')) {
          errorMessage = 'Permission denied. Please log out and log in again.';
        } else if (errorMessage.contains('unavailable')) {
          errorMessage =
              'Service unavailable. Please check your internet connection.';
        } else if (errorMessage.contains('deadline-exceeded') ||
            errorMessage.contains('timed out')) {
          errorMessage = 'Request timed out. Please try again.';
        }

        SnackbarHelper.showError(context, errorMessage);
      }
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auctionsAsync = ref.watch(auctionsStreamProvider);
    final isWeb = size.width > 600;
    final imageHeight = isWeb ? 400.0 : size.height * 0.4;

    return Scaffold(
      backgroundColor: PremiumTheme.background,
      body: auctionsAsync.when(
        data: (auctions) {
          final auction = auctions.firstWhere(
            (a) => a.id == widget.auctionId,
            orElse: () => throw Exception('Auction not found'),
          );

          final isActive =
              auction.status == AuctionStatus.active &&
              auction.endTime.isAfter(DateTime.now());
          final timeRemaining = Helpers.getTimeRemaining(auction.endTime);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Premium App Bar with Hero Image
              SliverAppBar(
                expandedHeight: imageHeight,
                pinned: true,
                backgroundColor: PremiumTheme.surface,
                leading: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: PremiumTheme.shadowSmall,
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back,
                        color: PremiumTheme.primary,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (auction.imageUrls.isNotEmpty)
                        Center(
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: CarouselSlider(
                              options: CarouselOptions(
                                height: imageHeight,
                                viewportFraction: 1.0,
                                autoPlay: auction.imageUrls.length > 1,
                                autoPlayInterval: const Duration(seconds: 4),
                                onPageChanged: (index, reason) {
                                  setState(() => _currentImageIndex = index);
                                },
                              ),
                              items: auction.imageUrls.asMap().entries.map((
                                entry,
                              ) {
                                return _buildImage(
                                  entry.value,
                                  isTappable: true,
                                  allImages: auction.imageUrls,
                                  imageIndex: entry.key,
                                );
                              }).toList(),
                            ),
                          ),
                        ),

                      // Image indicators
                      if (auction.imageUrls.length > 1)
                        Positioned(
                          bottom: 16,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: auction.imageUrls.asMap().entries.map((
                              entry,
                            ) {
                              return Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _currentImageIndex == entry.key
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.4),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Content
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isWeb ? 900 : double.infinity,
                    ),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Padding(
                        padding: EdgeInsets.all(isWeb ? 24 : 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Status & Category Row
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: isActive
                                        ? const LinearGradient(
                                            colors: [
                                              Color(0xFF4CAF50),
                                              Color(0xFF66BB6A),
                                            ],
                                          )
                                        : const LinearGradient(
                                            colors: [
                                              Color(0xFF757575),
                                              Color(0xFF9E9E9E),
                                            ],
                                          ),
                                    borderRadius: BorderRadius.circular(
                                      PremiumTheme.radius20,
                                    ),
                                  ),
                                  child: Text(
                                    isActive ? 'LIVE AUCTION' : 'ENDED',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: PremiumTheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(
                                        PremiumTheme.radius20,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.category_outlined,
                                          size: 14,
                                          color: PremiumTheme.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            auction.category,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: PremiumTheme.primary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Title
                            Text(
                              auction.title,
                              style: PremiumTheme.getTextTheme().displaySmall,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 16),

                            // Price Card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: PremiumTheme.primaryGradient,
                                borderRadius: BorderRadius.circular(
                                  PremiumTheme.radius16,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: PremiumTheme.primary.withValues(
                                      alpha: 0.3,
                                    ),
                                    blurRadius: 16,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Current Bid',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white70,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            Helpers.formatCurrency(
                                              auction.highestBid,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Column(
                                      children: [
                                        const Icon(
                                          Icons.people,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${auction.bidCount}',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Time Remaining
                            if (isActive)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: PremiumTheme.surfaceVariant,
                                  borderRadius: BorderRadius.circular(
                                    PremiumTheme.radius12,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: PremiumTheme.warning.withValues(
                                          alpha: 0.1,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.access_time,
                                        color: PremiumTheme.warning,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Time Remaining',
                                            style: PremiumTheme.getTextTheme()
                                                .bodySmall,
                                          ),
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              timeRemaining,
                                              style: PremiumTheme.getTextTheme()
                                                  .titleMedium
                                                  ?.copyWith(
                                                    color: PremiumTheme.warning,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 20),

                            // Description
                            Text(
                              'Description',
                              style: PremiumTheme.getTextTheme().titleLarge,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              auction.description,
                              style: PremiumTheme.getTextTheme().bodyLarge
                                  ?.copyWith(
                                    height: 1.6,
                                    color: PremiumTheme.textSecondary,
                                  ),
                            ),
                            const SizedBox(height: 32),

                            // Place Bid Section
                            if (isActive) ...[
                              Text(
                                'Place Your Bid',
                                style: PremiumTheme.getTextTheme().titleLarge,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: PremiumTextField(
                                      controller: _bidController,
                                      hint: 'Enter amount',
                                      prefixIcon: Icons.attach_money,
                                      keyboardType: TextInputType.number,
                                      enabled: !_isPlacingBid,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: 120,
                                    child: PremiumButton(
                                      text: 'Bid',
                                      onPressed: () => _placeBid(auction),
                                      isLoading: _isPlacingBid,
                                      icon: Icons.gavel,
                                      height: 56,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),
                            ],

                            // Bid History
                            Text(
                              'Bid History',
                              style: PremiumTheme.getTextTheme().titleLarge,
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 80, color: PremiumTheme.error),
              const SizedBox(height: 16),
              Text(
                'Failed to Load Auction',
                style: PremiumTheme.getTextTheme().titleLarge,
              ),
              const SizedBox(height: 16),
              PremiumButton(
                text: 'Retry',
                onPressed: () => ref.invalidate(auctionsStreamProvider),
                width: 120,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BidsList extends ConsumerWidget {
  final String auctionId;

  const _BidsList({required this.auctionId});

  Future<void> _deleteBid(
    BuildContext context,
    WidgetRef ref,
    String bidId,
  ) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bid'),
        content: const Text(
          'Are you sure you want to delete this bid? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: PremiumTheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final bidService = BidService();
        await bidService.deleteBid(bidId);
        if (context.mounted) {
          SnackbarHelper.showSuccess(context, 'Bid deleted successfully');
        }
      } catch (e) {
        if (context.mounted) {
          SnackbarHelper.showError(context, 'Failed to delete bid: $e');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bidsAsync = ref.watch(bidsForAuctionProvider(auctionId));
    final currentUser = ref.watch(authServiceProvider).currentUser;

    return bidsAsync.when(
      data: (bids) {
        if (bids.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: PremiumTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(PremiumTheme.radius16),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.history,
                      size: 64,
                      color: PremiumTheme.textMuted,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No Bids Yet',
                      style: PremiumTheme.getTextTheme().titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Be the first to place a bid!',
                      style: PremiumTheme.getTextTheme().bodyMedium?.copyWith(
                        color: PremiumTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final bid = bids[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: BidCard(
                  bid: bid,
                  isHighest: index == 0,
                  userName: 'Bidder ${bid.userId.substring(0, 6)}',
                  currentUserId: currentUser?.uid,
                  onDelete: () => _deleteBid(context, ref, bid.id),
                ),
              );
            }, childCount: bids.length),
          ),
        );
      },
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, stack) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text('Error loading bids: $error'),
        ),
      ),
    );
  }
}

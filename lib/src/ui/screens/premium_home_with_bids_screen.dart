import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:convert';

import '../../providers/auction_provider.dart';
import '../../models/auction_model.dart';
import '../../utils/helpers.dart';
import '../widgets/premium_auction_card.dart';
import '../widgets/premium_empty_state.dart';
import '../widgets/premium_animations.dart';
import '../theme/premium_theme.dart';
import 'premium_auction_detail_screen.dart';

class PremiumHomeWithBidsScreen extends ConsumerStatefulWidget {
  const PremiumHomeWithBidsScreen({super.key});

  @override
  ConsumerState<PremiumHomeWithBidsScreen> createState() =>
      _PremiumHomeWithBidsScreenState();
}

class _PremiumHomeWithBidsScreenState
    extends ConsumerState<PremiumHomeWithBidsScreen>
    with SingleTickerProviderStateMixin {
  String _selectedCategory = 'All';
  final _searchController = TextEditingController();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  List<AuctionModel> _filterActiveAuctions(List<AuctionModel> auctions) {
    var filtered = auctions
        .where(
          (a) =>
              a.status == AuctionStatus.active &&
              a.endTime.isAfter(DateTime.now()),
        )
        .toList();

    if (_selectedCategory != 'All') {
      filtered = filtered
          .where((a) => a.category == _selectedCategory)
          .toList();
    }

    final query = _searchController.text.toLowerCase();
    if (query.isNotEmpty) {
      filtered = filtered.where((a) {
        return a.title.toLowerCase().contains(query) ||
            a.description.toLowerCase().contains(query);
      }).toList();
    }

    return filtered;
  }

  // Future<void> _deleteBid(String bidId, String auctionId) async {
  //   final confirmed = await PremiumConfirmDialog.show(
  //     context,
  //     title: 'Delete Bid',
  //     message: 'Are you sure you want to delete this bid?',
  //     confirmText: 'Delete',
  //     cancelText: 'Cancel',
  //     isDangerous: true,
  //   );

  //   if (confirmed == true) {
  //     try {
  //       PremiumLoadingOverlay.show(context);
  //       await _bidService.deleteBid(bidId);
  //       if (mounted) {
  //         PremiumLoadingOverlay.hide(context);
  //         PremiumSnackbar.show(
  //           context,
  //           message: 'Bid deleted successfully',
  //           type: PremiumSnackbarType.success,
  //         );
  //         setState(() {});
  //       }
  //     } catch (e) {
  //       if (mounted) {
  //         PremiumLoadingOverlay.hide(context);
  //         PremiumSnackbar.show(
  //           context,
  //           message: 'Failed to delete bid: $e',
  //           type: PremiumSnackbarType.error,
  //         );
  //       }
  //     }
  //   }
  // }

  /// Build image widget that handles both base64 and network URLs
  Widget _buildCarouselImage(String imageUrl) {
    // Check if image is base64 encoded
    if (imageUrl.startsWith('data:image')) {
      try {
        final base64String = imageUrl.split(',').last;
        final bytes = base64Decode(base64String);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => Container(
            color: Colors.grey[300],
            child: const Icon(Icons.broken_image, size: 48),
          ),
        );
      } catch (e) {
        return Container(
          color: Colors.grey[300],
          child: const Icon(Icons.broken_image, size: 48),
        );
      }
    }

    // Network URL
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, __) => Container(
        color: Colors.grey[300],
        child: const Center(child: CircularProgressIndicator()),
      ),
      errorWidget: (_, __, ___) => Container(
        color: Colors.grey[300],
        child: const Icon(Icons.broken_image, size: 48),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auctionsAsync = ref.watch(auctionsStreamProvider);

    // Responsive breakpoints
    final isMobile = size.width < 600;
    final isTablet = size.width >= 600 && size.width < 900;
    final isDesktop = size.width >= 900;

    final crossAxisCount = isDesktop ? 4 : (isTablet ? 3 : 2);
    final heroBannerHeight = size.height * (isMobile ? 0.25 : 0.3);

    return Scaffold(
      backgroundColor: PremiumTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(auctionsStreamProvider);
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // App Bar with Hamburger
              SliverAppBar(
                floating: true,
                snap: true,
                backgroundColor: Colors.white,
                elevation: 0,
                leading: null,
                automaticallyImplyLeading: false,
                expandedHeight: 70,
                collapsedHeight: 70,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: EdgeInsets.zero,
                  background: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'EKS Bidding',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Hero Banner
              auctionsAsync.when(
                data: (auctions) {
                  final featuredAuctions = _filterActiveAuctions(
                    auctions,
                  ).take(5).toList();

                  if (featuredAuctions.isEmpty) {
                    return const SliverToBoxAdapter(child: SizedBox.shrink());
                  }

                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: CarouselSlider(
                        options: CarouselOptions(
                          height: heroBannerHeight.clamp(200.0, 350.0),
                          viewportFraction: isMobile ? 0.92 : 0.88,
                          enlargeCenterPage: true,
                          enlargeFactor: 0.25,
                          autoPlay: true,
                          autoPlayInterval: const Duration(seconds: 6),
                          autoPlayCurve: Curves.easeInOutCubic,
                        ),
                        items: featuredAuctions.map((auction) {
                          return Builder(
                            builder: (context) => BouncyTap(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PremiumAuctionDetailScreen(
                                      auctionId: auction.id,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                width: size.width,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.15),
                                      blurRadius: 20,
                                      spreadRadius: 2,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: auction.imageUrls.isNotEmpty
                                          ? _buildCarouselImage(
                                              auction.imageUrls.first,
                                            )
                                          : Container(
                                              color: Colors.grey[300],
                                              child: const Icon(
                                                Icons.image,
                                                size: 48,
                                              ),
                                            ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Colors.black.withOpacity(0.75),
                                          ],
                                          stops: [0.4, 1.0],
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 20,
                                      left: 20,
                                      right: 20,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            auction.title,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 20,
                                              fontWeight: FontWeight.w800,
                                              height: 1.2,
                                              letterSpacing: -0.3,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  Helpers.formatCurrency(
                                                    auction.highestBid > 0
                                                        ? auction.highestBid
                                                        : auction.startingPrice,
                                                  ),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: -0.2,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withOpacity(0.25),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withOpacity(0.3),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.timer_rounded,
                                                      color: Colors.white,
                                                      size: 14,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      Helpers.getTimeRemaining(
                                                        auction.endTime,
                                                      ),
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
                loading: () =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
                error: (_, __) =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),

              // Tab Bar for Bid Sections
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.grey.shade200,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          spreadRadius: 0,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        gradient: PremiumTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: PremiumTheme.primary.withOpacity(0.35),
                            blurRadius: 10,
                            spreadRadius: 0,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.grey.shade600,
                      labelStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                      tabs: [
                        Tab(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Active'),
                          ),
                        ),
                        Tab(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Newest'),
                          ),
                        ),
                        Tab(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Ending Soon'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Tab Bar View Content
              auctionsAsync.when(
                data: (auctions) {
                  final activeAuctions = _filterActiveAuctions(auctions);
                  final newestBids = _filterActiveAuctions(auctions)
                    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
                  final endingSoon = _filterActiveAuctions(auctions)
                    ..sort((a, b) => a.endTime.compareTo(b.endTime));

                  return SliverToBoxAdapter(
                    child: SizedBox(
                      height: size.height * 0.6,
                      child: TabBarView(
                        controller: _tabController,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _buildAuctionGrid(
                            activeAuctions,
                            crossAxisCount,
                            size,
                          ),
                          _buildAuctionGrid(newestBids, crossAxisCount, size),
                          _buildAuctionGrid(endingSoon, crossAxisCount, size),
                        ],
                      ),
                    ),
                  );
                },
                loading: () => SliverToBoxAdapter(
                  child: Container(
                    height: size.height * 0.5,
                    color: PremiumTheme.background,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Loading auctions...',
                          style: PremiumTheme.getTextTheme().bodyMedium
                              ?.copyWith(color: PremiumTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                error: (error, stack) {
                  return SliverToBoxAdapter(
                    child: SizedBox(
                      height: size.height * 0.5,
                      child: PremiumErrorState(
                        message: 'Failed to load auctions: ${error.toString()}',
                        onRetry: () => ref.invalidate(auctionsStreamProvider),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuctionGrid(
    List<AuctionModel> auctions,
    int crossAxisCount,
    Size size,
  ) {
    if (auctions.isEmpty) {
      return const Center(
        child: PremiumEmptyState(
          icon: Icons.gavel_rounded,
          title: 'No Auctions',
          message: 'No auctions available at the moment',
        ),
      );
    }

    return GridView.builder(
      key: ValueKey('grid_${auctions.length}'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      physics: const BouncingScrollPhysics(),
      cacheExtent: 500,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.78,
      ),
      itemCount: auctions.length,
      itemBuilder: (context, index) {
        final auction = auctions[index];
        return PremiumAuctionCard(
          auction: auction,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    PremiumAuctionDetailScreen(auctionId: auction.id),
              ),
            );
          },
        );
      },
    );
  }
}

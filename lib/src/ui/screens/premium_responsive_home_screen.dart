import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../providers/auction_provider.dart';
import '../../providers/category_provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../models/auction_model.dart';
import '../widgets/premium_auction_card.dart';
import '../widgets/premium_components.dart';
import '../widgets/premium_shimmer.dart';
import '../widgets/premium_empty_state.dart';
import '../theme/premium_theme.dart';
import 'premium_auction_detail_screen.dart';
import 'premium_notifications_screen.dart';

class PremiumResponsiveHomeScreen extends ConsumerStatefulWidget {
  const PremiumResponsiveHomeScreen({super.key});

  @override
  ConsumerState<PremiumResponsiveHomeScreen> createState() =>
      _PremiumResponsiveHomeScreenState();
}

class _PremiumResponsiveHomeScreenState
    extends ConsumerState<PremiumResponsiveHomeScreen> {
  String _selectedCategory = 'All';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AuctionModel> _filterAuctions(List<AuctionModel> auctions) {
    final now = DateTime.now();
    var filtered = auctions
        .where(
          (a) => a.status == AuctionStatus.active && a.endTime.isAfter(now),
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

    filtered.sort((a, b) => a.endTime.compareTo(b.endTime));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final auctionsAsync = ref.watch(auctionsStreamProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);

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
            ref.invalidate(categoriesStreamProvider);
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                backgroundColor: Colors.white,
                elevation: 0,
                automaticallyImplyLeading: false,
                title: Text(
                  'Discover',
                  style: PremiumTheme.getTextTheme().titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: PremiumTheme.textPrimary,
                  ),
                ),
                actions: [
                  Consumer(
                    builder: (context, ref, _) {
                      final authService = ref.watch(authServiceProvider);
                      final userId = authService.currentUser?.uid;

                      if (userId == null) {
                        return IconButton(
                          icon: Icon(
                            Icons.notifications_outlined,
                            color: PremiumTheme.primary,
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const PremiumNotificationsScreen(),
                              ),
                            );
                          },
                        );
                      }

                      final unreadCountAsync = ref.watch(unreadCountProvider);
                      final unreadCount = unreadCountAsync.maybeWhen(
                        data: (count) => count,
                        orElse: () => 0,
                      );
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.notifications_outlined,
                              color: PremiumTheme.primary,
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const PremiumNotificationsScreen(),
                                ),
                              );
                            },
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1,
                                  ),
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  unreadCount > 9
                                      ? '9+'
                                      : unreadCount.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ),

              // Hero Banner Carousel
              auctionsAsync.when(
                data: (auctions) {
                  final now = DateTime.now();
                  final featuredAuctions = auctions
                      .where(
                        (a) =>
                            a.status == AuctionStatus.active &&
                            a.endTime.isAfter(now),
                      )
                      .take(5)
                      .toList();

                  if (featuredAuctions.isEmpty) {
                    return const SliverToBoxAdapter(child: SizedBox.shrink());
                  }

                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: CarouselSlider(
                        options: CarouselOptions(
                          height: heroBannerHeight,
                          viewportFraction: isMobile ? 0.9 : 0.85,
                          enlargeCenterPage: true,
                          autoPlay: true,
                          autoPlayInterval: const Duration(seconds: 5),
                          autoPlayAnimationDuration: const Duration(
                            milliseconds: 800,
                          ),
                          autoPlayCurve: Curves.fastOutSlowIn,
                        ),
                        items: featuredAuctions.map((auction) {
                          return _HeroBannerCard(
                            auction: auction,
                            height: heroBannerHeight,
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
                loading: () => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Container(
                      height: heroBannerHeight,
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      child: PremiumShimmer(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: PremiumTheme.shadowPremiumCard,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                error: (_, __) =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),

              // Categories Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    'Categories',
                    style: PremiumTheme.getTextTheme().titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              categoriesAsync.when(
                loading: () => SliverToBoxAdapter(
                  child: SizedBox(
                    height: 52,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      physics: const BouncingScrollPhysics(),
                      itemCount: 6,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: ShimmerBox(
                          width: 100,
                          height: 52,
                          borderRadius: 26,
                        ),
                      ),
                    ),
                  ),
                ),
                error: (_, __) =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
                data: (categories) {
                  final allCategories = [
                    'All',
                    ...categories.map((c) => c.name),
                  ];
                  return SliverToBoxAdapter(
                    child: SizedBox(
                      height: 52,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        physics: const BouncingScrollPhysics(),
                        itemCount: allCategories.length,
                        itemBuilder: (context, index) {
                          final category = allCategories[index];
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: PremiumCategoryChip(
                              label: category,
                              isSelected: _selectedCategory == category,
                              onTap: () =>
                                  setState(() => _selectedCategory = category),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),

              // Live Auctions Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Live Auctions',
                          style: PremiumTheme.getTextTheme().titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.filter_list_rounded),
                        color: PremiumTheme.primary,
                        iconSize: 24,
                      ),
                    ],
                  ),
                ),
              ),

              // Auctions Grid
              auctionsAsync.when(
                data: (auctions) {
                  final filteredAuctions = _filterAuctions(auctions);

                  if (filteredAuctions.isEmpty) {
                    return const SliverFillRemaining(
                      child: PremiumEmptyState(
                        icon: Icons.gavel_rounded,
                        title: 'No Auctions Found',
                        message:
                            'Try adjusting your search or filters to discover amazing items',
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: 0.75,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final auction = filteredAuctions[index];
                        return PremiumAuctionCard(
                          auction: auction,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PremiumAuctionDetailScreen(
                                  auctionId: auction.id,
                                ),
                              ),
                            );
                          },
                        );
                      }, childCount: filteredAuctions.length),
                    ),
                  );
                },
                loading: () => SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: 0.75,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => const ShimmerAuctionCard(),
                      childCount: 6,
                    ),
                  ),
                ),
                error: (error, stack) => SliverFillRemaining(
                  child: Center(child: Text('Error: $error')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBannerCard extends StatelessWidget {
  final AuctionModel auction;
  final double height;

  const _HeroBannerCard({required this.auction, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: PremiumTheme.shadowPremiumCard,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Image
            CachedNetworkImage(
              imageUrl: auction.imageUrls.isNotEmpty
                  ? auction.imageUrls[0]
                  : '',
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: Colors.grey[200],
                child: const Center(child: CircularProgressIndicator()),
              ),
              errorWidget: (context, url, error) => Container(
                color: Colors.grey[300],
                child: const Icon(Icons.error, size: 48),
              ),
            ),

            // Gradient Overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
            ),

            // Content
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    auction.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Current Bid: \$${auction.highestBid.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'View',
                          style: TextStyle(
                            color: PremiumTheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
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
    );
  }
}

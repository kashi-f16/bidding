import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../providers/auction_provider.dart';
import '../../providers/category_provider.dart';
import '../../services/notification_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../models/auction_model.dart';
import '../widgets/premium_auction_card.dart';
import '../widgets/premium_components.dart';
import '../widgets/premium_shimmer.dart';
import '../widgets/premium_empty_state.dart';
import '../theme/premium_theme.dart';
import 'premium_auction_detail_screen.dart';
import 'premium_notifications_screen.dart';

class PremiumHomeScreen extends ConsumerStatefulWidget {
  const PremiumHomeScreen({super.key});

  @override
  ConsumerState<PremiumHomeScreen> createState() => _PremiumHomeScreenState();
}

class _PremiumHomeScreenState extends ConsumerState<PremiumHomeScreen>
    with SingleTickerProviderStateMixin {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final _searchController = TextEditingController();
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );
    _animationController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  List<AuctionModel> _filterAuctions(List<AuctionModel> auctions) {
    var filtered = auctions;

    if (_selectedCategory != 'All') {
      filtered = filtered
          .where((a) => a.category == _selectedCategory)
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((a) {
        return a.title.toLowerCase().contains(query) ||
            a.description.toLowerCase().contains(query) ||
            a.keywords.any((k) => k.toLowerCase().contains(query));
      }).toList();
    }

    final now = DateTime.now();
    filtered = filtered
        .where(
          (a) => a.status == AuctionStatus.active && a.endTime.isAfter(now),
        )
        .toList();
    filtered.sort((a, b) => a.endTime.compareTo(b.endTime));

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final crossAxisCount = size.width > 900
        ? 4
        : size.width > 600
        ? 3
        : 2;

    final auctionsAsync = ref.watch(auctionsStreamProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);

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
              // Premium App Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Discover',
                              style: PremiumTheme.getTextTheme().displayMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Find exclusive items',
                              style: PremiumTheme.getTextTheme().bodyMedium
                                  ?.copyWith(color: PremiumTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      StreamBuilder<int>(
                        stream: () {
                          final userId = ref
                              .watch(authServiceProvider)
                              .currentUser
                              ?.uid;
                          if (userId == null) return Stream.value(0);
                          return ref
                              .watch(notificationServiceProvider)
                              .streamUnreadCount(userId);
                        }(),
                        builder: (context, snapshot) {
                          final unreadCount = snapshot.data ?? 0;
                          return GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const PremiumNotificationsScreen(),
                                ),
                              );
                            },
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: PremiumTheme.primaryGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: PremiumTheme.primary.withValues(
                                          alpha: 0.3,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.notifications_outlined,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                if (unreadCount > 0)
                                  Positioned(
                                    right: -2,
                                    top: -2,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 20,
                                        minHeight: 20,
                                      ),
                                      child: Text(
                                        unreadCount > 99
                                            ? '99+'
                                            : unreadCount.toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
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
                      padding: const EdgeInsets.only(bottom: 24),
                      child: CarouselSlider(
                        options: CarouselOptions(
                          height: size.width > 900
                              ? 450
                              : (size.width > 600 ? 380 : 320),
                          viewportFraction: size.width > 900
                              ? 0.65
                              : (size.width > 600 ? 0.8 : 0.9),
                          enlargeCenterPage: true,
                          autoPlay: true,
                          autoPlayInterval: const Duration(seconds: 5),
                          autoPlayAnimationDuration: const Duration(
                            milliseconds: 800,
                          ),
                          autoPlayCurve: Curves.fastOutSlowIn,
                        ),
                        items: featuredAuctions.map((auction) {
                          return _HeroBanner(auction: auction);
                        }).toList(),
                      ),
                    ),
                  );
                },
                loading: () => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Container(
                      height: size.width > 900
                          ? 450
                          : (size.width > 600 ? 380 : 320),
                      margin: const EdgeInsets.symmetric(horizontal: 20),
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
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Text(
                    'Categories',
                    style: PremiumTheme.getTextTheme().titleLarge,
                  ),
                ),
              ),

              categoriesAsync.when(
                loading: () => SliverToBoxAdapter(
                  child: SizedBox(
                    height: 52,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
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
                        padding: const EdgeInsets.symmetric(horizontal: 20),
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

              // Auctions Grid Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Live Auctions',
                          style: PremiumTheme.getTextTheme().titleLarge,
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
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: 0.85,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final auction = filteredAuctions[index];
                        return SlideTransition(
                          position: _slideAnimation,
                          child: FadeTransition(
                            opacity: _animationController,
                            child: PremiumAuctionCard(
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
                            ),
                          ),
                        );
                      }, childCount: filteredAuctions.length),
                    ),
                  );
                },
                loading: () => SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: 0.85,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => const ShimmerAuctionCard(),
                      childCount: 6,
                    ),
                  ),
                ),
                error: (error, stack) => SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 80,
                          color: PremiumTheme.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to Load Auctions',
                          style: PremiumTheme.getTextTheme().titleLarge,
                        ),
                        const SizedBox(height: 8),
                        PremiumButton(
                          text: 'Retry',
                          onPressed: () {
                            ref.invalidate(auctionsStreamProvider);
                          },
                          width: 120,
                          height: 48,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  final AuctionModel auction;

  const _HeroBanner({required this.auction});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PremiumTheme.radius20),
        boxShadow: PremiumTheme.shadowLarge,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          ClipRRect(
            borderRadius: BorderRadius.circular(PremiumTheme.radius20),
            child: CachedNetworkImage(
              imageUrl: auction.imageUrls.isNotEmpty
                  ? auction.imageUrls[0]
                  : '',
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: PremiumTheme.surfaceDim,
                child: const Center(child: CircularProgressIndicator()),
              ),
              errorWidget: (context, url, error) => Container(
                color: PremiumTheme.surfaceDim,
                child: const Icon(Icons.error),
              ),
            ),
          ),

          // Gradient Overlay
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PremiumTheme.radius20),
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
            left: 20,
            right: 20,
            bottom: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: PremiumTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(PremiumTheme.radius20),
                  ),
                  child: const Text(
                    'FEATURED',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  auction.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.gavel, color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      '\$${auction.highestBid.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

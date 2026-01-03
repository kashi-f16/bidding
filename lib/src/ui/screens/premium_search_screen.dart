import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auction_provider.dart';
import '../../providers/category_provider.dart';
import '../../models/auction_model.dart';
import '../theme/premium_theme.dart';
import '../widgets/premium_animations.dart';
import '../widgets/premium_auction_card.dart';
import '../widgets/premium_shimmer.dart';
import '../widgets/premium_empty_state.dart';
import 'premium_auction_detail_screen.dart';

class PremiumSearchScreen extends ConsumerStatefulWidget {
  const PremiumSearchScreen({super.key});

  @override
  ConsumerState<PremiumSearchScreen> createState() =>
      _PremiumSearchScreenState();
}

class _PremiumSearchScreenState extends ConsumerState<PremiumSearchScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _sortBy = 'newest';
  late AnimationController _searchAnimationController;
  late Animation<double> _searchScaleAnimation;

  @override
  void initState() {
    super.initState();
    _searchAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _searchScaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _searchAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchAnimationController.dispose();
    super.dispose();
  }

  List<AuctionModel> _filterAndSortAuctions(List<AuctionModel> auctions) {
    var filtered = auctions;

    if (_selectedCategory != 'All') {
      filtered = filtered
          .where((auction) => auction.category == _selectedCategory)
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      final lowerQuery = _searchQuery.toLowerCase();
      filtered = filtered.where((auction) {
        return auction.title.toLowerCase().contains(lowerQuery) ||
            auction.description.toLowerCase().contains(lowerQuery);
      }).toList();
    }

    switch (_sortBy) {
      case 'ending_soon':
        filtered.sort((a, b) => a.endTime.compareTo(b.endTime));
        break;
      case 'highest_bid':
        filtered.sort((a, b) => b.highestBid.compareTo(a.highestBid));
        break;
      case 'newest':
      default:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final auctionsAsync = ref.watch(auctionsStreamProvider);
    final categoriesAsync = ref.watch(categoriesListProvider);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: PremiumTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Search Header
            SlideInAnimation(
              delay: const Duration(milliseconds: 100),
              child: Container(
                padding: const EdgeInsets.all(20),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: PremiumTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.search_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Search Auctions',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: PremiumTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ScaleTransition(
                      scale: _searchScaleAnimation,
                      child: Container(
                        decoration: BoxDecoration(
                          color: PremiumTheme.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _searchQuery.isNotEmpty
                                ? PremiumTheme.primary
                                : Colors.grey[300]!,
                            width: 2,
                          ),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            setState(() => _searchQuery = value);
                            _searchAnimationController.forward().then((_) {
                              _searchAnimationController.reverse();
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Search by title or description...',
                            hintStyle: TextStyle(
                              color: PremiumTheme.textSecondary,
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: _searchQuery.isNotEmpty
                                  ? PremiumTheme.primary
                                  : PremiumTheme.textSecondary,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? BouncyTap(
                                    onTap: () {
                                      setState(() {
                                        _searchController.clear();
                                        _searchQuery = '';
                                      });
                                    },
                                    child: Icon(
                                      Icons.clear_rounded,
                                      color: PremiumTheme.textSecondary,
                                    ),
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          'Sort by:',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: PremiumTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _SortChip(
                                  label: 'Newest',
                                  value: 'newest',
                                  isSelected: _sortBy == 'newest',
                                  onTap: () =>
                                      setState(() => _sortBy = 'newest'),
                                ),
                                const SizedBox(width: 8),
                                _SortChip(
                                  label: 'Ending Soon',
                                  value: 'ending_soon',
                                  isSelected: _sortBy == 'ending_soon',
                                  onTap: () =>
                                      setState(() => _sortBy = 'ending_soon'),
                                ),
                                const SizedBox(width: 8),
                                _SortChip(
                                  label: 'Highest Bid',
                                  value: 'highest_bid',
                                  isSelected: _sortBy == 'highest_bid',
                                  onTap: () =>
                                      setState(() => _sortBy = 'highest_bid'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Category Filters
            categoriesAsync.when(
              data: (categories) {
                if (categories.isEmpty) return const SizedBox.shrink();

                return SlideInAnimation(
                  delay: const Duration(milliseconds: 200),
                  child: Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        _CategoryChip(
                          label: 'All',
                          isSelected: _selectedCategory == 'All',
                          onTap: () =>
                              setState(() => _selectedCategory = 'All'),
                        ),
                        ...categories.map((category) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: _CategoryChip(
                              label: category.name,
                              isSelected: _selectedCategory == category.name,
                              onTap: () {
                                setState(
                                  () => _selectedCategory = category.name,
                                );
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // Results
            Expanded(
              child: auctionsAsync.when(
                data: (auctions) {
                  final filtered = _filterAndSortAuctions(auctions);

                  if (filtered.isEmpty) {
                    return PremiumEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No Results Found',
                      message: _searchQuery.isEmpty
                          ? 'Try browsing different categories'
                          : 'Try adjusting your search criteria',
                    );
                  }

                  final crossAxisCount = size.width < 600
                      ? 2
                      : size.width < 900
                      ? 3
                      : 4;

                  return GridView.builder(
                    padding: const EdgeInsets.all(20),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final auction = filtered[index];
                      return StaggeredFadeIn(
                        index: index,
                        delay: const Duration(milliseconds: 50),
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
                      );
                    },
                  );
                },
                loading: () => GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: 6,
                  itemBuilder: (context, index) => const ShimmerBox(
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
                error: (error, _) => PremiumEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Error Loading Auctions',
                  message: 'Failed to load auctions. Please try again.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final String value;
  final bool isSelected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.value,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected ? PremiumTheme.primaryGradient : null,
          color: isSelected ? null : Colors.grey[200],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : PremiumTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected ? PremiumTheme.primaryGradient : null,
          color: isSelected ? null : PremiumTheme.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : PremiumTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}

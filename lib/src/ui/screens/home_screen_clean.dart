import 'package:flutter/material.dart' hide ErrorWidget;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../providers/auction_provider.dart';
import '../../providers/category_provider.dart';
import '../../models/auction_model.dart';
import '../widgets/auction_card_widget.dart';
import '../widgets/category_chip_widget.dart';
import '../widgets/common_widgets.dart';
import 'auction_detail_screen.dart';

class HomeScreenModern extends ConsumerStatefulWidget {
  const HomeScreenModern({super.key});

  @override
  ConsumerState<HomeScreenModern> createState() => _HomeScreenModernState();
}

class _HomeScreenModernState extends ConsumerState<HomeScreenModern> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AuctionModel> _filterAuctions(List<AuctionModel> auctions) {
    var filtered = auctions;

    // Filter by category
    if (_selectedCategory != 'All') {
      filtered = filtered
          .where((a) => a.category == _selectedCategory)
          .toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((a) {
        return a.title.toLowerCase().contains(query) ||
            a.description.toLowerCase().contains(query) ||
            a.keywords.any((k) => k.toLowerCase().contains(query));
      }).toList();
    }

    // Only active auctions
    final now = DateTime.now();
    filtered = filtered
        .where(
          (a) => a.status == AuctionStatus.active && a.endTime.isAfter(now),
        )
        .toList();

    // Sort by end time (ending soon first)
    filtered.sort((a, b) => a.endTime.compareTo(b.endTime));

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final crossAxisCount = size.width > 600 ? 3 : 2;

    final auctionsAsync = ref.watch(auctionsStreamProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(auctionsStreamProvider);
            ref.invalidate(categoriesStreamProvider);
          },
          child: CustomScrollView(
            slivers: [
              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Discover Auctions',
                        style: GoogleFonts.montserrat(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Find unique items and place your bids',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Search Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search auctions...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 20),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) => setState(() => _searchQuery = value),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              // Categories
              categoriesAsync.when(
                data: (categories) {
                  final allCategories = [
                    'All',
                    ...categories.map((c) => c.name),
                  ];
                  return SliverToBoxAdapter(
                    child: SizedBox(
                      height: 44,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: allCategories.length,
                        itemBuilder: (context, index) {
                          final category = allCategories[index];
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: CategoryChip(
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
                loading: () =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
                error: (_, __) =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // Auctions Grid
              auctionsAsync.when(
                data: (auctions) {
                  final filteredAuctions = _filterAuctions(auctions);

                  if (filteredAuctions.isEmpty) {
                    return SliverFillRemaining(
                      child: EmptyStateWidget(
                        icon: Icons.gavel_outlined,
                        title: 'No Auctions Found',
                        message: _searchQuery.isNotEmpty
                            ? 'Try adjusting your search or filters'
                            : 'Check back later for new auctions',
                        actionLabel: _searchQuery.isNotEmpty
                            ? 'Clear Search'
                            : null,
                        onAction: _searchQuery.isNotEmpty
                            ? () {
                                setState(() {
                                  _searchController.clear();
                                  _searchQuery = '';
                                });
                              }
                            : null,
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: 0.72,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final auction = filteredAuctions[index];
                        return AuctionCard(
                          auction: auction,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    AuctionDetailScreen(auctionId: auction.id),
                              ),
                            );
                          },
                        );
                      }, childCount: filteredAuctions.length),
                    ),
                  );
                },
                loading: () => const SliverFillRemaining(
                  child: Center(child: LoadingWidget()),
                ),
                error: (error, stack) => SliverFillRemaining(
                  child: ErrorWidget(
                    message: 'Failed to load auctions',
                    onRetry: () => ref.invalidate(auctionsStreamProvider),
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

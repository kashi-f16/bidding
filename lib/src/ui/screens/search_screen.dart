import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auction_provider.dart';
import '../../providers/category_provider.dart';
import '../widgets/auction_card_widget.dart';
import '../widgets/category_chip_widget.dart';
import '../widgets/common_widgets.dart';
import '../../utils/constants.dart';
import 'auction_detail_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _sortBy = 'newest'; // newest, ending_soon, highest_bid

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<dynamic> _filterAndSortAuctions(List<dynamic> auctions) {
    var filtered = auctions;

    // Apply category filter
    if (_selectedCategory != 'All') {
      filtered = filtered
          .where((auction) => auction.category == _selectedCategory)
          .toList();
    }

    // Apply search query
    if (_searchQuery.isNotEmpty) {
      final lowerQuery = _searchQuery.toLowerCase();
      filtered = filtered.where((auction) {
        return auction.title.toLowerCase().contains(lowerQuery) ||
            auction.description.toLowerCase().contains(lowerQuery);
      }).toList();
    }

    // Apply sorting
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
    final theme = Theme.of(context);
    final auctionsAsync = ref.watch(auctionsStreamProvider);
    final categoriesAsync = ref.watch(categoriesListProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Search Header
            Container(
              padding: EdgeInsets.all(AppConstants.spacing16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  bottom: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title Row
                  Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: theme.colorScheme.primary,
                        size: 28,
                      ),
                      SizedBox(width: AppConstants.spacing8),
                      Text(
                        'Search Auctions',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppConstants.spacing16),

                  // Search Field
                  TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search by title or description...',
                      prefixIcon: Icon(
                        Icons.search,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.borderRadius12,
                        ),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppConstants.spacing16,
                        vertical: AppConstants.spacing12,
                      ),
                    ),
                  ),
                  SizedBox(height: AppConstants.spacing16),

                  // Sort Options
                  Row(
                    children: [
                      Text(
                        'Sort by:',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(width: AppConstants.spacing8),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _SortChip(
                                label: 'Newest',
                                value: 'newest',
                                isSelected: _sortBy == 'newest',
                                onTap: () => setState(() => _sortBy = 'newest'),
                              ),
                              SizedBox(width: AppConstants.spacing8),
                              _SortChip(
                                label: 'Ending Soon',
                                value: 'ending_soon',
                                isSelected: _sortBy == 'ending_soon',
                                onTap: () =>
                                    setState(() => _sortBy = 'ending_soon'),
                              ),
                              SizedBox(width: AppConstants.spacing8),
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

            // Category Filters
            categoriesAsync.when(
              data: (categories) {
                if (categories.isEmpty) return const SizedBox.shrink();

                return Container(
                  height: 60,
                  padding: EdgeInsets.symmetric(
                    vertical: AppConstants.spacing8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      bottom: BorderSide(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(
                      horizontal: AppConstants.spacing16,
                    ),
                    children: [
                      CategoryChip(
                        label: 'All',
                        isSelected: _selectedCategory == 'All',
                        onTap: () => setState(() => _selectedCategory = 'All'),
                      ),
                      ...categories.map((category) {
                        return Padding(
                          padding: EdgeInsets.only(left: AppConstants.spacing8),
                          child: CategoryChip(
                            label: category.name,
                            isSelected: _selectedCategory == category.name,
                            onTap: () {
                              setState(() => _selectedCategory = category.name);
                            },
                          ),
                        );
                      }),
                    ],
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
                    return EmptyStateWidget(
                      icon: Icons.search_off_outlined,
                      title: 'No Results Found',
                      message: _searchQuery.isEmpty
                          ? 'Try browsing different categories'
                          : 'Try adjusting your search criteria',
                    );
                  }

                  final size = MediaQuery.of(context).size;
                  final crossAxisCount = size.width > 600 ? 3 : 2;

                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final auction = filtered[index];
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
                    },
                  );
                },
                loading: () => const Center(child: LoadingWidget()),
                error: (error, _) => EmptyStateWidget(
                  icon: Icons.error_outline,
                  title: 'Error Loading Auctions',
                  message: 'Failed to load auctions. Please try again.',
                  actionLabel: 'Retry',
                  onAction: () => ref.refresh(auctionsStreamProvider),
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
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.spacing12,
          vertical: AppConstants.spacing8,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppConstants.borderRadius20),
          border: Border.all(
            color: isSelected ? theme.colorScheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? theme.colorScheme.onPrimaryContainer
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

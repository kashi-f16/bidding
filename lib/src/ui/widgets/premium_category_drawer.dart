import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/premium_theme.dart';
import '../../providers/category_provider.dart';
import 'premium_animations.dart';

/// Premium Category Drawer with back button and category filtering
class PremiumCategoryDrawer extends ConsumerStatefulWidget {
  final String selectedCategory;
  final Function(String) onCategorySelected;

  const PremiumCategoryDrawer({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  ConsumerState<PremiumCategoryDrawer> createState() =>
      _PremiumCategoryDrawerState();
}

class _PremiumCategoryDrawerState extends ConsumerState<PremiumCategoryDrawer> {
  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final size = MediaQuery.of(context).size;

    return Drawer(
      width: size.width < 600 ? size.width * 0.75 : 320,
      child: Container(
        color: Colors.white,
        child: SafeArea(
          child: Column(
            children: [
              // Header with back button
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  gradient: PremiumTheme.primaryGradient,
                  boxShadow: [
                    BoxShadow(
                      color: PremiumTheme.primary.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Back button (icon only, compact)
                    BouncyTap(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Categories',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Browse by category',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Categories List
              Expanded(
                child: categoriesAsync.when(
                  data: (categories) {
                    final allCategories = [
                      _CategoryItem(
                        name: 'All',
                        icon: Icons.apps_rounded,
                        color: PremiumTheme.primary,
                      ),
                      ..._getCategoryItems(categories),
                    ];

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: allCategories.length,
                      itemBuilder: (context, index) {
                        final item = allCategories[index];
                        final isSelected = widget.selectedCategory == item.name;

                        return StaggeredFadeIn(
                          index: index,
                          delay: Duration(milliseconds: 50),
                          child: _CategoryCard(
                            item: item,
                            isSelected: isSelected,
                            onTap: () {
                              widget.onCategorySelected(item.name);
                              Navigator.of(context).pop();
                            },
                          ),
                        );
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: Colors.red[300],
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Failed to load categories',
                            style: TextStyle(
                              color: PremiumTheme.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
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

  List<_CategoryItem> _getCategoryItems(List<dynamic> categories) {
    final categoryIcons = {
      'Electronics': Icons.devices_rounded,
      'Fashion': Icons.checkroom_rounded,
      'Home': Icons.home_rounded,
      'Sports': Icons.sports_basketball_rounded,
      'Art': Icons.palette_rounded,
      'Books': Icons.menu_book_rounded,
      'Toys': Icons.toys_rounded,
      'Automotive': Icons.directions_car_rounded,
      'Jewelry': Icons.diamond_rounded,
      'Collectibles': Icons.collections_rounded,
    };

    final categoryColors = [
      const Color(0xFF5E35B1), // Deep Purple
      const Color(0xFF1E88E5), // Blue
      const Color(0xFF43A047), // Green
      const Color(0xFFFB8C00), // Orange
      const Color(0xFFE53935), // Red
      const Color(0xFF8E24AA), // Purple
      const Color(0xFF00ACC1), // Cyan
      const Color(0xFF7CB342), // Light Green
      const Color(0xFFF4511E), // Deep Orange
      const Color(0xFF3949AB), // Indigo
    ];

    return categories.asMap().entries.map((entry) {
      final index = entry.key;
      final category = entry.value;
      final name = category is String ? category : category.name;

      return _CategoryItem(
        name: name,
        icon: categoryIcons[name] ?? Icons.category_rounded,
        color: categoryColors[index % categoryColors.length],
      );
    }).toList();
  }
}

class _CategoryItem {
  final String name;
  final IconData icon;
  final Color color;

  _CategoryItem({required this.name, required this.icon, required this.color});
}

class _CategoryCard extends StatelessWidget {
  final _CategoryItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    item.color.withOpacity(0.15),
                    item.color.withOpacity(0.05),
                  ],
                )
              : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? item.color : Colors.grey[200]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        colors: [item.color, item.color.withOpacity(0.7)],
                      )
                    : null,
                color: isSelected ? null : item.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                item.icon,
                color: isSelected ? Colors.white : item.color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.name,
                style: TextStyle(
                  color: isSelected ? item.color : PremiumTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: item.color, size: 20),
          ],
        ),
      ),
    );
  }
}

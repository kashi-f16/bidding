import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/category_model.dart';
import '../services/category_service.dart';

final categoryServiceProvider = Provider<CategoryService>(
  (ref) => CategoryService(),
);

// Stream all categories
final categoriesStreamProvider = StreamProvider<List<Category>>((ref) {
  final categoryService = ref.watch(categoryServiceProvider);
  return categoryService.getCategories();
});

// Get categories as list (for dropdowns)
final categoriesListProvider = FutureProvider<List<Category>>((ref) async {
  final categoryService = ref.watch(categoryServiceProvider);
  return await categoryService.getCategoriesList();
});

// Get category names as strings
final categoryNamesProvider = Provider<List<String>>((ref) {
  final categories = ref.watch(categoriesStreamProvider);
  return categories.when(
    data: (list) => list.map((c) => c.name).toList(),
    loading: () => [],
    error: (_, __) => [],
  );
});

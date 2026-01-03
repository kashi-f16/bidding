import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';
import '../utils/constants.dart';

class CategoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<Category>> getCategories() {
    return _firestore.collection('categories').orderBy('name').snapshots().map((
      snapshot,
    ) {
      final categories = snapshot.docs
          .map((doc) => Category.fromFirestore(doc))
          .toList();

      if (categories.isEmpty) {
        return AppConstants.defaultCategories
            .map(
              (name) => Category(
                id: name.toLowerCase(),
                name: name,
                createdAt: DateTime.now(),
              ),
            )
            .toList();
      }

      return categories;
    });
  }

  Future<List<Category>> getCategoriesList() async {
    try {
      final snapshot = await _firestore
          .collection('categories')
          .orderBy('name')
          .get();

      final categories = snapshot.docs
          .map((doc) => Category.fromFirestore(doc))
          .toList();

      if (categories.isEmpty) {
        return AppConstants.defaultCategories
            .map(
              (name) => Category(
                id: name.toLowerCase(),
                name: name,
                createdAt: DateTime.now(),
              ),
            )
            .toList();
      }

      return categories;
    } catch (e) {
      return AppConstants.defaultCategories
          .map(
            (name) => Category(
              id: name.toLowerCase(),
              name: name,
              createdAt: DateTime.now(),
            ),
          )
          .toList();
    }
  }

  Future<void> addCategory(String name, {String? icon}) async {
    try {
      final categoryData = {
        'name': name,
        'icon': icon,
        'createdAt': DateTime.now(),
      };

      await _firestore.collection('categories').add(categoryData);
    } catch (e) {
      throw 'Failed to add category: $e';
    }
  }

  Future<void> deleteCategory(String categoryId) async {
    try {
      await _firestore.collection('categories').doc(categoryId).delete();
    } catch (e) {
      throw 'Failed to delete category: $e';
    }
  }

  Future<Category?> getCategoryById(String categoryId) async {
    try {
      final doc = await _firestore
          .collection('categories')
          .doc(categoryId)
          .get();
      if (doc.exists) {
        return Category.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get category: $e';
    }
  }
}

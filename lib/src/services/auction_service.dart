import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../models/auction_model.dart';

class AuctionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Create a new auction
  Future<String> createAuction({
    required String title,
    required String description,
    required List<XFile> images,
    required double startingPrice,
    required String category,
    required DateTime endTime,
    required String createdBy,
  }) async {
    try {
      // Upload images first
      final imageUrls = await _uploadImages(images, createdBy);

      // Create auction document
      final auctionData = {
        'title': title,
        'description': description,
        'imageUrls': imageUrls,
        'startingPrice': startingPrice,
        'highestBid': 0.0,
        'category': category,
        'endTime': endTime,
        'createdAt': DateTime.now(),
        'createdBy': createdBy,
        'status': 'active',
      };

      final docRef = await _firestore.collection('auctions').add(auctionData);
      return docRef.id;
    } catch (e) {
      throw 'Failed to create auction: $e';
    }
  }

  // Convert images to Base64 strings (FREE - no Firebase Storage needed)
  Future<List<String>> _uploadImages(List<XFile> images, String userId) async {
    final List<String> imageUrls = [];

    for (final image in images) {
      try {
        // Read image bytes
        final bytes = await image.readAsBytes();

        // Convert to base64
        final base64String = base64Encode(bytes);

        // Create data URL (can be used directly in Image.network or Image.memory)
        final dataUrl = 'data:image/jpeg;base64,$base64String';

        imageUrls.add(dataUrl);
      } catch (e) {
        // Skip failed images - errors are handled silently
        // Consider using a proper logging framework for production
      }
    }

    return imageUrls;
  }

  // Get all auctions stream
  Stream<List<AuctionModel>> getAuctions() {
    return _firestore
        .collection('auctions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AuctionModel.fromFirestore(doc))
              .toList();
        });
  }

  // Get active auctions
  Stream<List<AuctionModel>> getActiveAuctions() {
    return _firestore
        .collection('auctions')
        .where('status', isEqualTo: 'active')
        .where('endTime', isGreaterThan: DateTime.now())
        .orderBy('endTime')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AuctionModel.fromFirestore(doc))
              .toList();
        });
  }

  // Get auctions by category
  Stream<List<AuctionModel>> getAuctionsByCategory(String category) {
    return _firestore
        .collection('auctions')
        .where('category', isEqualTo: category)
        .where('status', isEqualTo: 'active')
        .where('endTime', isGreaterThan: DateTime.now())
        .orderBy('endTime')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AuctionModel.fromFirestore(doc))
              .toList();
        });
  }

  // Get auction by ID
  Future<AuctionModel?> getAuctionById(String auctionId) async {
    try {
      final doc = await _firestore.collection('auctions').doc(auctionId).get();
      if (doc.exists) {
        return AuctionModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get auction: $e';
    }
  }

  // Get user's auctions
  Stream<List<AuctionModel>> getUserAuctions(String userId) {
    return _firestore
        .collection('auctions')
        .where('createdBy', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AuctionModel.fromFirestore(doc))
              .toList();
        });
  }

  // Update auction (only by creator)
  Future<void> updateAuction({
    required String auctionId,
    required String userId,
    String? title,
    String? description,
    List<XFile>? newImages,
    double? startingPrice,
    String? category,
    DateTime? endTime,
  }) async {
    try {
      final auction = await getAuctionById(auctionId);
      if (auction == null || auction.createdBy != userId) {
        throw 'Unauthorized or auction not found';
      }

      final updates = <String, dynamic>{};

      if (title != null) updates['title'] = title;
      if (description != null) updates['description'] = description;
      if (startingPrice != null) updates['startingPrice'] = startingPrice;
      if (category != null) updates['category'] = category;
      if (endTime != null) updates['endTime'] = endTime;

      if (newImages != null && newImages.isNotEmpty) {
        final newImageUrls = await _uploadImages(newImages, userId);
        updates['imageUrls'] = [...auction.imageUrls, ...newImageUrls];
      }

      await _firestore.collection('auctions').doc(auctionId).update(updates);
    } catch (e) {
      throw 'Failed to update auction: $e';
    }
  }

  // Delete auction (only by creator)
  Future<void> deleteAuction(String auctionId, String userId) async {
    try {
      final auction = await getAuctionById(auctionId);
      if (auction == null || auction.createdBy != userId) {
        throw 'Unauthorized or auction not found';
      }

      // Delete images from storage
      for (final imageUrl in auction.imageUrls) {
        try {
          final ref = _storage.refFromURL(imageUrl);
          await ref.delete();
        } catch (_) {
          // Continue even if image deletion fails
        }
      }

      // Delete auction document
      await _firestore.collection('auctions').doc(auctionId).delete();

      // Delete all bids for this auction
      final bids = await _firestore
          .collection('bids')
          .where('auctionId', isEqualTo: auctionId)
          .get();

      for (final bid in bids.docs) {
        await bid.reference.delete();
      }
    } catch (e) {
      throw 'Failed to delete auction: $e';
    }
  }

  // End auction manually (only by creator)
  Future<void> endAuction(String auctionId, String userId) async {
    try {
      final auction = await getAuctionById(auctionId);
      if (auction == null || auction.createdBy != userId) {
        throw 'Unauthorized or auction not found';
      }

      await _firestore.collection('auctions').doc(auctionId).update({
        'status': 'ended',
      });
    } catch (e) {
      throw 'Failed to end auction: $e';
    }
  }

  // Search auctions
  Future<List<AuctionModel>> searchAuctions(String query) async {
    try {
      final snapshot = await _firestore
          .collection('auctions')
          .where('status', isEqualTo: 'active')
          .where('endTime', isGreaterThan: DateTime.now())
          .get();

      final auctions = snapshot.docs
          .map((doc) => AuctionModel.fromFirestore(doc))
          .where(
            (auction) =>
                auction.title.toLowerCase().contains(query.toLowerCase()) ||
                auction.description.toLowerCase().contains(
                  query.toLowerCase(),
                ) ||
                auction.category.toLowerCase().contains(query.toLowerCase()),
          )
          .toList();

      return auctions;
    } catch (e) {
      throw 'Failed to search auctions: $e';
    }
  }

  // Get categories
  Future<List<String>> getCategories() async {
    try {
      final snapshot = await _firestore.collection('categories').get();
      return snapshot.docs.map((doc) => doc['name'] as String).toList();
    } catch (e) {
      // Return default categories if collection doesn't exist
      return [
        'Electronics',
        'Vehicles',
        'Real Estate',
        'Art',
        'Collectibles',
        'Other',
      ];
    }
  }
}

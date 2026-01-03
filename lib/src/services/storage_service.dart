import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../utils/cross_platform_image.dart';
import 'dart:io' show File;

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Helper to upload file on mobile (avoid calling on Web)
  Future<TaskSnapshot> _putFile(Reference ref, dynamic file) async {
    return await ref.putFile(file as File);
  }

  // Upload CrossPlatformImage to Firebase Storage
  Future<String> uploadCrossPlatformImage({
    required CrossPlatformImage image,
    required String path,
    required String fileName,
  }) async {
    try {
      final ref = _storage.ref().child('$path/$fileName');
      final bytes = await image.getBytes();
      final uploadTask = await ref.putData(bytes);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to upload image: $e';
    }
  }

  // Upload single file to Firebase Storage (for backwards compatibility)
  Future<String> uploadFile({
    required dynamic file,
    required String path,
    required String fileName,
  }) async {
    try {
      final ref = _storage.ref().child('$path/$fileName');

      if (kIsWeb) {
        // For web, file should already be bytes
        final bytes = file as Uint8List;
        final uploadTask = await ref.putData(bytes);
        return await uploadTask.ref.getDownloadURL();
      } else {
        // For mobile, use putFile with dart:io File
        final uploadTask = await _putFile(ref, file);
        return await uploadTask.ref.getDownloadURL();
      }
    } catch (e) {
      throw 'Failed to upload file: $e';
    }
  }

  // Upload bytes directly (useful for web)
  Future<String> uploadBytes({
    required Uint8List bytes,
    required String path,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    try {
      final ref = _storage.ref().child('$path/$fileName');
      final uploadTask = await ref.putData(
        bytes,
        SettableMetadata(contentType: contentType),
      );
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to upload bytes: $e';
    }
  }

  // Upload multiple CrossPlatformImages
  Future<List<String>> uploadCrossPlatformImages({
    required List<CrossPlatformImage> images,
    required String path,
  }) async {
    final List<String> urls = [];

    for (int i = 0; i < images.length; i++) {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
      final url = await uploadCrossPlatformImage(
        image: images[i],
        path: path,
        fileName: fileName,
      );
      urls.add(url);
    }

    return urls;
  }

  // Upload user avatar (CrossPlatformImage)
  Future<String> uploadUserAvatar(
    String userId,
    CrossPlatformImage image,
  ) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_avatar.jpg';
    return await uploadCrossPlatformImage(
      image: image,
      path: 'avatars/$userId',
      fileName: fileName,
    );
  }

  // Delete file from Firebase Storage
  Future<void> deleteFile(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      throw 'Failed to delete file: $e';
    }
  }

  // Delete multiple files
  Future<void> deleteFiles(List<String> urls) async {
    for (final url in urls) {
      try {
        await deleteFile(url);
      } catch (_) {
        // Continue deleting other files even if one fails
      }
    }
  }

  // Get file metadata
  Future<FullMetadata> getFileMetadata(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      return await ref.getMetadata();
    } catch (e) {
      throw 'Failed to get file metadata: $e';
    }
  }

  // Check if file exists
  Future<bool> fileExists(String path) async {
    try {
      final ref = _storage.ref().child(path);
      await ref.getDownloadURL();
      return true;
    } catch (_) {
      return false;
    }
  }

  // Get download URL for existing file
  Future<String> getDownloadUrl(String path) async {
    try {
      final ref = _storage.ref().child(path);
      return await ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to get download URL: $e';
    }
  }

  // List all files in a directory
  Future<List<Reference>> listFiles(String path) async {
    try {
      final ref = _storage.ref().child(path);
      final result = await ref.listAll();
      return result.items;
    } catch (e) {
      throw 'Failed to list files: $e';
    }
  }

  // Upload profile image (CrossPlatformImage)
  Future<String> uploadProfileImage({
    required CrossPlatformImage image,
    required String userId,
  }) async {
    final fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
    return await uploadCrossPlatformImage(
      image: image,
      path: 'users/$userId/profile',
      fileName: fileName,
    );
  }

  // Upload auction images (CrossPlatformImages)
  Future<List<String>> uploadAuctionImages({
    required List<CrossPlatformImage> images,
    required String auctionId,
  }) async {
    return await uploadCrossPlatformImages(
      images: images,
      path: 'auctions/$auctionId/images',
    );
  }

  // Get file size
  Future<int> getFileSize(String url) async {
    try {
      final metadata = await getFileMetadata(url);
      return metadata.size ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // Validate image file type
  bool isValidImageFile(String fileName) {
    final validExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp'];
    final extension = fileName.split('.').last.toLowerCase();
    return validExtensions.contains(extension);
  }
}

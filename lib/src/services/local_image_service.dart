import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/cross_platform_image.dart';

/// Service for handling local image storage and picking
class LocalImageService {
  final ImagePicker _picker = ImagePicker();

  // Maximum file size in bytes (20MB)
  static const int _maxFileSize = 20 * 1024 * 1024;

  /// Pick image from camera or gallery with validation
  Future<CrossPlatformImage?> pickImage({
    required BuildContext context,
    ImageSource? source,
  }) async {
    try {
      // Show source selection if not specified
      if (source == null) {
        source = await _showImageSourceDialog(context);
        if (source == null) return null;
      }

      // Pick image
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (pickedFile == null) return null;

      // Create cross-platform image
      final crossImage = await CrossPlatformImage.fromXFile(pickedFile);

      // Validate image size
      final bytes = await crossImage.getBytes();
      if (bytes.length > _maxFileSize) {
        if (context.mounted) {
          _showErrorDialog(context, 'Image too large. Maximum size is 20MB.');
        }
        return null;
      }

      return crossImage;
    } catch (e) {
      if (context.mounted) {
        _showErrorDialog(context, 'Failed to pick image: $e');
      }
      return null;
    }
  }

  /// Pick multiple images for auction creation
  Future<List<CrossPlatformImage>> pickMultipleImages({
    required BuildContext context,
    int maxImages = 5,
  }) async {
    try {
      final List<XFile> pickedFiles = await _picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (pickedFiles.isEmpty) return [];

      // Validate count
      if (pickedFiles.length > maxImages) {
        if (context.mounted) {
          _showErrorDialog(
            context,
            'You can only select up to $maxImages images',
          );
        }
        return [];
      }

      final List<CrossPlatformImage> validFiles = [];

      // Convert and validate each image
      for (final pickedFile in pickedFiles) {
        final crossImage = await CrossPlatformImage.fromXFile(pickedFile);
        final bytes = await crossImage.getBytes();

        if (bytes.length <= _maxFileSize) {
          validFiles.add(crossImage);
        }
      }

      return validFiles;
    } catch (e) {
      if (context.mounted) {
        _showErrorDialog(context, 'Failed to pick images: $e');
      }
      return [];
    }
  }

  /// Show image source selection dialog
  Future<ImageSource?> _showImageSourceDialog(BuildContext context) async {
    return await showDialog<ImageSource>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Select Image Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, size: 32),
              title: const Text('Camera'),
              subtitle: const Text('Take a new photo'),
              onTap: () => Navigator.of(dialogContext).pop(ImageSource.camera),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library, size: 32),
              title: const Text('Gallery'),
              subtitle: const Text('Choose from gallery'),
              onTap: () => Navigator.of(dialogContext).pop(ImageSource.gallery),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  /// Show error dialog
  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

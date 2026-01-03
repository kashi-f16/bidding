import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Conditional import for File operations
import 'file_image_helper_stub.dart'
    if (dart.library.io) 'file_image_helper_io.dart';

/// Cross-platform image wrapper that works on both Web and Mobile
class CrossPlatformImage {
  final String? path;
  final Uint8List? bytes;
  final String? name;

  CrossPlatformImage({this.path, this.bytes, this.name});

  /// Create from XFile (works on all platforms)
  static Future<CrossPlatformImage> fromXFile(XFile xFile) async {
    if (kIsWeb) {
      final bytes = await xFile.readAsBytes();
      return CrossPlatformImage(
        bytes: bytes,
        name: xFile.name,
        path: xFile.path,
      );
    } else {
      return CrossPlatformImage(path: xFile.path, name: xFile.name);
    }
  }

  /// Get bytes (works on all platforms)
  Future<Uint8List> getBytes() async {
    if (bytes != null) {
      return bytes!;
    } else if (path != null && !kIsWeb) {
      // Only import and use dart:io File on non-Web platforms
      return await _readFileBytes(path!);
    }
    throw Exception('No image data available');
  }

  /// Helper to read file bytes (only called on mobile)
  static Future<Uint8List> _readFileBytes(String path) async {
    return await FileImageHelper.readFileBytes(path);
  }

  /// Check if has data
  bool get hasData => bytes != null || path != null;

  /// Get display name
  String get displayName => name ?? path?.split('/').last ?? 'image';
}

/// Widget to display cross-platform image
class CrossPlatformImageWidget extends StatelessWidget {
  final CrossPlatformImage image;
  final double? width;
  final double? height;
  final BoxFit fit;

  const CrossPlatformImageWidget({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      // On Web, always use bytes
      if (image.bytes != null) {
        return Image.memory(
          image.bytes!,
          width: width,
          height: height,
          fit: fit,
        );
      }
    } else {
      // On Mobile, prefer file path
      if (image.path != null) {
        return _buildFileImage(image.path!, width, height, fit);
      } else if (image.bytes != null) {
        return Image.memory(
          image.bytes!,
          width: width,
          height: height,
          fit: fit,
        );
      }
    }

    // Fallback to bytes if available
    if (image.bytes != null) {
      return Image.memory(image.bytes!, width: width, height: height, fit: fit);
    }

    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: const Icon(Icons.image_not_supported),
    );
  }

  /// Build image from file (only called on mobile)
  static Widget _buildFileImage(
    String path,
    double? width,
    double? height,
    BoxFit fit,
  ) {
    return FileImageHelper.buildFileImage(path, width, height, fit);
  }
}

/// Get ImageProvider for cross-platform use
ImageProvider? getCrossPlatformImageProvider(CrossPlatformImage image) {
  if (kIsWeb) {
    // On Web, always use MemoryImage
    if (image.bytes != null) {
      return MemoryImage(image.bytes!);
    }
  } else {
    // On Mobile, prefer FileImage
    if (image.path != null) {
      return _getFileImageProvider(image.path!);
    } else if (image.bytes != null) {
      return MemoryImage(image.bytes!);
    }
  }

  // Fallback to bytes
  if (image.bytes != null) {
    return MemoryImage(image.bytes!);
  }
  return null;
}

/// Get FileImage provider (only called on mobile)
ImageProvider _getFileImageProvider(String path) {
  return FileImageHelper.getFileImageProvider(path);
}

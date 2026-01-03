import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Stub implementation for platforms where dart:io is not available
class FileImageHelper {
  static Future<Uint8List> readFileBytes(String path) async {
    throw UnsupportedError('File operations not supported on this platform');
  }

  static Widget buildFileImage(
    String path,
    double? width,
    double? height,
    BoxFit fit,
  ) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: const Icon(Icons.image_not_supported),
    );
  }

  static ImageProvider getFileImageProvider(String path) {
    throw UnsupportedError('File operations not supported on this platform');
  }
}

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Implementation for platforms with dart:io support (mobile, desktop)
class FileImageHelper {
  static Future<Uint8List> readFileBytes(String path) async {
    final file = File(path);
    return await file.readAsBytes();
  }

  static Widget buildFileImage(
    String path,
    double? width,
    double? height,
    BoxFit fit,
  ) {
    return Image.file(File(path), width: width, height: height, fit: fit);
  }

  static ImageProvider getFileImageProvider(String path) {
    return FileImage(File(path));
  }
}

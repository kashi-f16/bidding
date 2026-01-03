import 'package:flutter/material.dart';

class AppColors {
  // Elegant neutral + accent palette
  static const Color primary = Color(0xFFEF4E4E); // rich coral (used as accent)
  static const Color secondary = Color(0xFF5B3E96); // deep indigo for headings
  static const Color accent = Color(0xFFFF7A6E); // warm accent for CTA
  static const Color background = Color(0xFFF7F6FA); // off-white
  static const Color scaffold = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFF7A7A8C);
  static const Color subtitle = Color(0xFF9A9AB0);
  static const Color success = Color(0xFF2E9D73);
  static const Color danger = Color(0xFFDE3B3B);
  static const Color shadow = Color(0x0A000000);
}

class AppStyles {
  // Spacing
  static const double gutter = 16.0;
  static const double small = 8.0;

  // Shapes
  static const double borderRadius = 14.0;
  static const double pillRadius = 28.0;

  // Elevation
  static const double cardElevation = 8.0;
  static const double smallElevation = 2.0;

  // Image & card ratios
  static const double cardImageAspect = 16 / 10;

  // Animation
  static const Duration shortAnimation = Duration(milliseconds: 180);
  static const Duration mediumAnimation = Duration(milliseconds: 300);
  static const Curve ease = Curves.easeOutCubic;
}

class AppTypography {
  static const TextStyle heading = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.secondary,
  );

  static const TextStyle title = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: Colors.black,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: Colors.black87,
  );

  static const TextStyle muted = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.subtitle,
  );
}

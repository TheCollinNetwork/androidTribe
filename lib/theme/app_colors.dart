import 'package:flutter/material.dart';

/// Colors pulled from the TribeBuilder reference video:
/// dark navy background, purple/violet accents, pink-to-orange
/// gradient for headers and primary actions.
class AppColors {
  AppColors._();

  static const background = Color(0xFF0B0A17);
  static const surface = Color(0xFF15131F);
  static const surfaceBorder = Color(0xFF2A2640);

  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFFADA8C2);

  static const accentPurple = Color(0xFF7C5CFC);
  static const success = Color(0xFF22C55E);

  static const gradientStart = Color(0xFFEC4899);
  static const gradientEnd = Color(0xFFF97316);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

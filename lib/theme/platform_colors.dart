import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The onboarding screen calls it "X / Twitter"; the dashboard just says "X".
String platformLabel(String platform) {
  final p = platform.toLowerCase();
  if (p == 'x / twitter' || p == 'twitter') return 'X';
  return platform;
}

/// Brand-ish colors for the little platform dots.
Color platformColor(String platform) {
  switch (platformLabel(platform).toLowerCase()) {
    case 'instagram':
      return const Color(0xFFE1306C);
    case 'tiktok':
      return const Color(0xFF25F4EE);
    case 'youtube':
      return const Color(0xFFFF0000);
    case 'x':
      return const Color(0xFF8899A6);
    case 'facebook':
      return const Color(0xFF1877F2);
    case 'threads':
      return const Color(0xFFB9B9C3);
    default:
      return AppColors.accentPurple;
  }
}

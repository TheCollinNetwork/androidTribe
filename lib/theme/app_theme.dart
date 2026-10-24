import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Apply with: MaterialApp(theme: AppTheme.theme, ...)
///
/// NOTE on fonts: the reference video uses a bold geometric sans for
/// headers. If you want to match it closely, add the `google_fonts`
/// package and swap `fontFamily` below for something like
/// GoogleFonts.manrope().fontFamily or GoogleFonts.poppins().fontFamily.
/// Left as the platform default here so this compiles without any
/// extra dependency.
class AppTheme {
  AppTheme._();

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accentPurple,
        brightness: Brightness.dark,
        surface: AppColors.surface,
      ),
      textTheme: ThemeData.dark().textTheme.apply(
            bodyColor: AppColors.textPrimary,
            displayColor: AppColors.textPrimary,
          ),
    );
  }
}

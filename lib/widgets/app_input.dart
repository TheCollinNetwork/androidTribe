import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Dark filled text-field style with a purple focus ring.
InputDecoration appFieldDecoration({required String hint}) {
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide: BorderSide(color: AppColors.surfaceBorder),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textSecondary),
    filled: true,
    fillColor: AppColors.surface,
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: AppColors.accentPurple, width: 1.5),
    ),
    contentPadding: const EdgeInsets.all(16),
  );
}

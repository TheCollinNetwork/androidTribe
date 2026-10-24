import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Bold white title at the top of a tab.
class ScreenTitle extends StatelessWidget {
  final String text;
  final double size;

  const ScreenTitle(this.text, {super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.textPrimary,
        fontSize: size,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

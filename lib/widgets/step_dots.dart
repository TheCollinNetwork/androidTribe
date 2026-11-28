import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A row of small dots showing progress through a short guide. The current
/// step is a longer pill; steps already reached are purple.
class StepDots extends StatelessWidget {
  final int count;
  final int current;

  const StepDots({super.key, required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: i == current ? 22 : 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: i <= current ? AppColors.accentPurple : AppColors.surfaceBorder,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}

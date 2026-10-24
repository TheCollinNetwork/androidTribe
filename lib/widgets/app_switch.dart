import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Toggle switch styled for the dark theme (purple when on).
class AppSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const AppSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: value,
      onChanged: onChanged,
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accentPurple
            : AppColors.surfaceBorder,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    );
  }
}

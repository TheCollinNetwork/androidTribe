import 'package:flutter/material.dart';

import '../theme/platform_colors.dart';

/// Colored circle that identifies a social platform.
class PlatformDot extends StatelessWidget {
  final String platform;
  final double size;

  const PlatformDot(this.platform, {super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: platformColor(platform),
      ),
    );
  }
}

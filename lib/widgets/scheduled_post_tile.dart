import 'package:flutter/material.dart';

import '../models/dashboard_models.dart';
import '../theme/app_colors.dart';
import '../theme/platform_colors.dart';
import '../utils/date_format.dart';
import 'app_card.dart';
import 'platform_dot.dart';

/// One scheduled post: platform dot, platform + caption, time on the right.
/// Used by both Today's Queue and the Calendar. Tap to open it.
class ScheduledPostTile extends StatelessWidget {
  final ScheduledPost post;
  final VoidCallback? onTap;

  const ScheduledPostTile({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    final due = !post.time.isAfter(DateTime.now());
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          PlatformDot(post.platform),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  platformLabel(post.platform),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  post.caption.replaceAll('\n', ' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatTime(post.time),
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
              ),
              if (due)
                const Text(
                  'Due',
                  style: TextStyle(
                    color: Color(0xFFFFB020),
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

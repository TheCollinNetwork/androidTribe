import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/platform_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/platform_dot.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/section_label.dart';
import '../../widgets/sparkline.dart';

class AnalyticsTab extends StatelessWidget {
  const AnalyticsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const ScreenTitle('Last 30 days'),
        const SizedBox(height: 14),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _StatCard('Followers', '12.4k', '+512')),
            SizedBox(width: 10),
            Expanded(child: _StatCard('Engagement', '6.8%', '+0.7')),
            SizedBox(width: 10),
            Expanded(child: _StatCard('Reach', '48.2k', '+11%')),
          ],
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('Follower trend'),
              const SizedBox(height: 10),
              Sparkline(
                values: MockData.followerTrend,
                color: AppColors.accentPurple,
                fill: true,
                height: 90,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionLabel('Top posts'),
        const SizedBox(height: 10),
        for (final post in MockData.topPosts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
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
                          post.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          platformLabel(post.platform),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    post.views,
                    style: const TextStyle(color: AppColors.success, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        const SectionLabel('Best times to post'),
        const SizedBox(height: 10),
        AppCard(
          child: Row(
            children: [
              for (var i = 0; i < MockData.bestTimes.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.accentPurple.withValues(
                          alpha: 0.25 + 0.6 * MockData.bestTimeStrength[i],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        MockData.bestTimes[i],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String delta;

  const _StatCard(this.label, this.value, this.delta);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            delta,
            style: const TextStyle(color: AppColors.success, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

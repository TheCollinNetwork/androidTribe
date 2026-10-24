import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../models/onboarding_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/platform_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/screen_title.dart';

class MoreTab extends StatelessWidget {
  final OnboardingData profile;

  /// Wipes saved onboarding data and returns to the onboarding flow.
  /// Only shown in debug builds.
  final Future<void> Function()? onResetOnboarding;

  const MoreTab({super.key, required this.profile, this.onResetOnboarding});

  void _comingSoon(BuildContext context, String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title is coming soon.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = profile.selectedPlatforms.isEmpty
        ? 'Link your accounts'
        : profile.selectedPlatforms.map(platformLabel).join(', ');

    final items = <_MoreItem>[
      const _MoreItem('Persona & voice', 'Edit how your posts sound'),
      _MoreItem('Connected accounts', accounts),
      const _MoreItem('API keys', 'Manage your provider keys'),
      const _MoreItem('Billing & plan', 'Your subscription'),
      const _MoreItem('Help & Support', 'Guides and contact us'),
    ];

    return ListView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const ScreenTitle('More'),
        const SizedBox(height: 14),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _MoreTile(
              item: item,
              onTap: () => _comingSoon(context, item.title),
            ),
          ),
        if (kDebugMode && onResetOnboarding != null) ...[
          const SizedBox(height: 16),
          _MoreTile(
            item: const _MoreItem(
              'Reset onboarding (dev only)',
              'Clears saved setup and restarts the walkthrough',
            ),
            onTap: () => onResetOnboarding!(),
          ),
        ],
      ],
    );
  }
}

class _MoreItem {
  final String title;
  final String subtitle;

  const _MoreItem(this.title, this.subtitle);
}

class _MoreTile extends StatelessWidget {
  final _MoreItem item;
  final VoidCallback onTap;

  const _MoreTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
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
          const Icon(
            Icons.chevron_right,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ],
      ),
    );
  }
}

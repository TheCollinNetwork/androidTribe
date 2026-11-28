import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/onboarding_data.dart';
import '../../services/schedule_controller.dart';
import '../../theme/app_colors.dart';
import '../../utils/platforms.dart';
import '../../widgets/app_card.dart';
import '../../widgets/momentum_ring.dart';
import '../../widgets/scheduled_post_tile.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/section_label.dart';
import '../../widgets/sparkline.dart';
import '../schedule/schedule_sheets.dart';

class DashboardTab extends StatelessWidget {
  final OnboardingData profile;

  /// Lets the checklist jump to another tab (e.g. More).
  final ValueChanged<int> onOpenTab;

  /// Whether an API key is saved for the active AI provider.
  final bool hasKey;

  /// Opens the "Add your key" screen.
  final VoidCallback onOpenKeys;

  /// How many platforms have a complete set of keys saved.
  final int connectedCount;

  /// Opens the "Connected accounts" screen.
  final VoidCallback onOpenAccounts;

  /// Saved scheduled posts (shared with Calendar and Create).
  final ScheduleController schedule;

  const DashboardTab({
    super.key,
    required this.profile,
    required this.onOpenTab,
    required this.hasKey,
    required this.onOpenKeys,
    required this.connectedCount,
    required this.onOpenAccounts,
    required this.schedule,
  });

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final stageName = profile.stageName.trim();
    final name = stageName.isEmpty ? 'there' : stageName;

    // Done-state comes from what the user already set up.
    final steps = [
      _ChecklistStep(
        'Build your persona',
        'Teach TribeBuilder your voice',
        profile.writingStyleReferences.trim().isNotEmpty,
        () => onOpenTab(4),
      ),
      _ChecklistStep(
        'Connect a platform',
        'Instagram, TikTok, YouTube',
        connectedCount > 0,
        onOpenAccounts,
      ),
      _ChecklistStep(
        'Add your key',
        'Powers content creation',
        hasKey,
        onOpenKeys,
      ),
    ];
    final doneCount = steps.where((s) => s.done).length;

    return ListView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        ScreenTitle('$_greeting, $name', size: 22),
        const SizedBox(height: 4),
        const Text(
          "Let's grow your tribe today.",
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        ),
        const SizedBox(height: 18),
        if (doneCount < steps.length) ...[
          _GettingStartedCard(steps: steps, doneCount: doneCount),
          const SizedBox(height: 12),
        ],
        SizedBox(
          height: 150,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: const [
              Expanded(child: _MomentumCard()),
              SizedBox(width: 12),
              Expanded(child: _TribeGrowthCard()),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _TodayQueue(profile: profile, schedule: schedule),
      ],
    );
  }
}

/// Posts scheduled for today. Tap one to edit, copy or share it.
class _TodayQueue extends StatelessWidget {
  final OnboardingData profile;
  final ScheduleController schedule;

  const _TodayQueue({required this.profile, required this.schedule});

  @override
  Widget build(BuildContext context) {
    final platforms = orderedPlatforms(profile.selectedPlatforms);
    return ListenableBuilder(
      listenable: schedule,
      builder: (context, _) {
        final queue = schedule.postsOn(DateTime.now());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel("Today's queue"),
            const SizedBox(height: 10),
            if (queue.isEmpty)
              const AppCard(
                child: Text(
                  'Nothing scheduled today. Schedule a post from Create or Calendar.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              )
            else
              for (final post in queue)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ScheduledPostTile(
                    post: post,
                    onTap: () => showEditScheduledPost(
                      context,
                      controller: schedule,
                      platforms: platforms,
                      post: post,
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _ChecklistStep {
  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;

  _ChecklistStep(this.title, this.subtitle, this.done, this.onTap);
}

class _GettingStartedCard extends StatelessWidget {
  final List<_ChecklistStep> steps;
  final int doneCount;

  const _GettingStartedCard({
    required this.steps,
    required this.doneCount,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      child: Column(
        children: [
          SectionLabel(
            'Getting started',
            trailing: Text(
              '$doneCount of ${steps.length} done',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 6),
          for (final step in steps)
            InkWell(
              onTap: step.onTap,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    _CheckCircle(done: step.done),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            step.subtitle,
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
                      color: AppColors.accentPurple,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  final bool done;

  const _CheckCircle({required this.done});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.accentPurple : Colors.transparent,
        border: Border.all(
          color: done ? AppColors.accentPurple : AppColors.textSecondary,
          width: 1.5,
        ),
      ),
      child: done
          ? const Icon(Icons.check, size: 14, color: Colors.white)
          : null,
    );
  }
}

class _MomentumCard extends StatelessWidget {
  const _MomentumCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel('Momentum'),
          Expanded(
            child: Center(
              child: MomentumRing(progress: MockData.momentum, size: 76),
            ),
          ),
          Center(
            child: Text(
              'to next goal',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _TribeGrowthCard extends StatelessWidget {
  const _TribeGrowthCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Tribe growth'),
          const SizedBox(height: 6),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '12,418',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              SizedBox(width: 6),
              Text(
                '+512 wk',
                style: TextStyle(color: AppColors.success, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Sparkline(
              values: MockData.tribeGrowthTrend,
              color: AppColors.gradientStart,
            ),
          ),
        ],
      ),
    );
  }
}

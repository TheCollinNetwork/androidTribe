import 'package:flutter/material.dart';

import '../../models/onboarding_data.dart';
import '../../services/post_generator.dart';
import '../../theme/app_colors.dart';
import '../analytics/analytics_tab.dart';
import '../calendar/calendar_tab.dart';
import '../create/create_tab.dart';
import '../more/more_tab.dart';
import 'dashboard_tab.dart';

/// The app's main screen: a top tab bar (Dashboard / Create / Calendar /
/// Analytics / More) with the selected tab's screen underneath.
class DashboardShell extends StatefulWidget {
  final OnboardingData profile;
  final Future<void> Function()? onResetOnboarding;

  const DashboardShell({
    super.key,
    required this.profile,
    this.onResetOnboarding,
  });

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  static const List<String> _tabs = [
    'Dashboard',
    'Create',
    'Calendar',
    'Analytics',
    'More',
  ];

  // Swap StubPostGenerator for a real LLM-backed one when it exists.
  final PostGenerator _generator = StubPostGenerator();

  int _index = 0;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _TopTabBar(labels: _tabs, selected: _index, onTap: _goTo),
            Expanded(
              // IndexedStack keeps every tab alive, so a half-written post
              // in Create survives a trip to Calendar and back.
              child: IndexedStack(
                index: _index,
                children: [
                  DashboardTab(profile: widget.profile, onOpenTab: _goTo),
                  CreateTab(profile: widget.profile, generator: _generator),
                  const CalendarTab(),
                  const AnalyticsTab(),
                  MoreTab(
                    profile: widget.profile,
                    onResetOnboarding: widget.onResetOnboarding,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopTabBar extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onTap;

  const _TopTabBar({
    required this.labels,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: i == selected
                            ? AppColors.accentPurple.withValues(alpha: 0.22)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: i == selected
                              ? AppColors.accentPurple.withValues(alpha: 0.5)
                              : Colors.transparent,
                        ),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            labels[i],
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: i == selected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: i == selected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Container(
          height: 2,
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        ),
      ],
    );
  }
}

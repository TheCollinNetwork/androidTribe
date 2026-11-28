import 'package:flutter/material.dart';

import '../../models/onboarding_data.dart';
import '../../services/app_services.dart';
import '../../services/key_store.dart';
import '../../theme/app_colors.dart';
import '../accounts/connected_accounts_screen.dart';
import '../analytics/analytics_tab.dart';
import '../calendar/calendar_tab.dart';
import '../create/create_tab.dart';
import '../keys/api_key_screen.dart';
import '../more/more_tab.dart';
import 'dashboard_tab.dart';

/// The app's main screen: a top tab bar (Dashboard / Create / Calendar /
/// Analytics / More) with the selected tab's screen underneath.
class DashboardShell extends StatefulWidget {
  final OnboardingData profile;

  /// Everything the screens need: storage, keys, schedule, AI, etc.
  final AppServices services;

  /// Debug-only shortcut that restarts the walkthrough.
  final Future<void> Function()? onResetOnboarding;

  /// Wipes every piece of data this app keeps on the device.
  final Future<void> Function() onEraseAllData;

  const DashboardShell({
    super.key,
    required this.profile,
    required this.services,
    required this.onEraseAllData,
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

  final GlobalKey<CalendarTabState> _calendarKey = GlobalKey<CalendarTabState>();

  AppServices get _services => widget.services;

  int _index = 0;
  bool _hasKey = false;
  int _connectedCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshKeyState();
    _refreshConnections();
    _services.schedule.load();
  }

  void _goTo(int index) => setState(() => _index = index);

  /// Opens the Calendar tab on [day].
  void _showCalendarDay(DateTime day) {
    _calendarKey.currentState?.showDay(day);
    _goTo(2);
  }

  /// Checks whether a key is saved for the active provider so the
  /// checklist, Create tab and More tab can reflect it.
  Future<void> _refreshKeyState() async {
    var hasKey = false;
    try {
      final provider =
          await resolveProvider(_services.keys, widget.profile.selectedLlm);
      final key = await _services.keys.readKey(provider);
      hasKey = key != null && key.trim().isNotEmpty;
    } catch (_) {
      hasKey = false;
    }
    if (!mounted) return;
    setState(() => _hasKey = hasKey);
  }

  /// Counts platforms that have a complete set of keys saved.
  Future<void> _refreshConnections() async {
    var count = 0;
    try {
      count = (await _services.platforms.connectedPlatforms()).length;
    } catch (_) {
      count = 0;
    }
    if (!mounted) return;
    setState(() => _connectedCount = count);
  }

  Future<void> _openAccounts() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConnectedAccountsScreen(
          store: _services.platforms,
          profile: widget.profile,
        ),
      ),
    );
    await _refreshConnections();
  }

  Future<void> _openKeys() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ApiKeyScreen(
          keyStore: _services.keys,
          tester: _services.keyTester,
          profile: widget.profile,
        ),
      ),
    );
    await _refreshKeyState();
  }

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
                  DashboardTab(
                    profile: widget.profile,
                    onOpenTab: _goTo,
                    hasKey: _hasKey,
                    onOpenKeys: _openKeys,
                    connectedCount: _connectedCount,
                    onOpenAccounts: _openAccounts,
                    schedule: _services.schedule,
                  ),
                  CreateTab(
                    profile: widget.profile,
                    generator: _services.generator,
                    hasKey: _hasKey,
                    onOpenKeys: _openKeys,
                    schedule: _services.schedule,
                    onViewCalendar: _showCalendarDay,
                  ),
                  CalendarTab(
                    key: _calendarKey,
                    profile: widget.profile,
                    schedule: _services.schedule,
                  ),
                  const AnalyticsTab(),
                  MoreTab(
                    profile: widget.profile,
                    hasKey: _hasKey,
                    onOpenKeys: _openKeys,
                    connectedCount: _connectedCount,
                    onOpenAccounts: _openAccounts,
                    onResetOnboarding: widget.onResetOnboarding,
                    onEraseAllData: widget.onEraseAllData,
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

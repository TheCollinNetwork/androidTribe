import 'package:flutter/material.dart';

import '../../models/dashboard_models.dart';
import '../../models/onboarding_data.dart';
import '../../services/schedule_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/platform_colors.dart';
import '../../utils/date_format.dart';
import '../../utils/platforms.dart';
import '../../widgets/app_card.dart';
import '../../widgets/scheduled_post_tile.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/section_label.dart';
import '../schedule/schedule_sheets.dart';

class CalendarTab extends StatefulWidget {
  final OnboardingData profile;
  final ScheduleController schedule;

  const CalendarTab({
    super.key,
    required this.profile,
    required this.schedule,
  });

  @override
  State<CalendarTab> createState() => CalendarTabState();
}

class CalendarTabState extends State<CalendarTab> {
  late DateTime _visibleMonth;
  late DateTime _selected;
  late final List<String> _platforms =
      orderedPlatforms(widget.profile.selectedPlatforms);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
  }

  /// Jumps to [day] (used after scheduling from the Create tab).
  void showDay(DateTime day) {
    setState(() {
      _visibleMonth = DateTime(day.year, day.month);
      _selected = DateTime(day.year, day.month, day.day);
    });
  }

  void _changeMonth(int delta) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    final now = DateTime.now();
    final isCurrentMonth = next.year == now.year && next.month == now.month;
    setState(() {
      _visibleMonth = next;
      _selected = isCurrentMonth ? DateTime(now.year, now.month, now.day) : next;
    });
  }

  void _addPost() {
    showAddScheduledPosts(
      context,
      controller: widget.schedule,
      platforms: _platforms,
      day: _selected,
    );
  }

  void _openPost(ScheduledPost post) {
    showEditScheduledPost(
      context,
      controller: widget.schedule,
      platforms: _platforms,
      post: post,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds whenever a post is added, changed or deleted anywhere.
    return ListenableBuilder(
      listenable: widget.schedule,
      builder: (context, _) => _buildContent(),
    );
  }

  Widget _buildContent() {
    final year = _visibleMonth.year;
    final month = _visibleMonth.month;
    final leadingBlanks = DateTime(year, month, 1).weekday - 1; // Monday first
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final weekCount = ((leadingBlanks + daysInMonth) / 7).ceil();
    final selectedPosts = widget.schedule.postsOn(_selected);

    return ListView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            Expanded(child: ScreenTitle('${monthName(month)} $year')),
            IconButton(
              onPressed: () => _changeMonth(-1),
              icon: const Icon(Icons.chevron_left),
              color: AppColors.textSecondary,
            ),
            IconButton(
              onPressed: () => _changeMonth(1),
              icon: const Icon(Icons.chevron_right),
              color: AppColors.textSecondary,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var week = 0; week < weekCount; week++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: _buildCell(week * 7 + col - leadingBlanks + 1, daysInMonth),
                ),
            ],
          ),
        const SizedBox(height: 20),
        SectionLabel(
          '${monthAbbrev(_selected.month)} ${_selected.day} · Scheduled',
          trailing: TextButton.icon(
            onPressed: _addPost,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add post'),
          ),
        ),
        const SizedBox(height: 6),
        if (selectedPosts.isEmpty)
          const AppCard(
            child: Text(
              'Nothing scheduled for this day. Tap Add post to schedule one, or make one in Create.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
            ),
          )
        else
          for (final post in selectedPosts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ScheduledPostTile(post: post, onTap: () => _openPost(post)),
            ),
      ],
    );
  }

  Widget _buildCell(int day, int daysInMonth) {
    if (day < 1 || day > daysInMonth) {
      return const SizedBox(height: 56);
    }

    final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
    final isSelected = isSameDay(date, _selected);
    final isToday = isSameDay(date, DateTime.now());
    final platforms = widget.schedule
        .postsOn(date)
        .map((p) => p.platform)
        .toSet()
        .take(3)
        .toList();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selected = date),
      child: Container(
        height: 52,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accentPurple.withValues(alpha: 0.22)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.accentPurple.withValues(alpha: 0.6)
                : isToday
                    ? AppColors.surfaceBorder
                    : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                color: (isSelected || isToday)
                    ? Colors.white
                    : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 6,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final p in platforms)
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: platformColor(p),
                      ),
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

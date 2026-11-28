import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/platform_colors.dart';
import '../utils/date_format.dart';
import 'app_card.dart';
import 'app_switch.dart';
import 'platform_dot.dart';

/// A day-and-time pair that can be tapped to change either one.
class DateTimeButtons extends StatelessWidget {
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  const DateTimeButtons({
    super.key,
    required this.value,
    required this.onChanged,
  });

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Allow keeping a date that has already passed (when editing).
    final first = value.isBefore(today)
        ? DateTime(value.year, value.month, value.day)
        : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: first,
      lastDate: DateTime(now.year + 2, now.month, now.day),
    );
    if (picked == null) return;
    onChanged(DateTime(picked.year, picked.month, picked.day, value.hour, value.minute));
  }

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value.hour, minute: value.minute),
    );
    if (picked == null) return;
    onChanged(DateTime(value.year, value.month, value.day, picked.hour, picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PickerChip(
            icon: Icons.event,
            label: formatDay(value),
            onTap: () => _pickDate(context),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PickerChip(
            icon: Icons.schedule,
            label: formatTime(value),
            onTap: () => _pickTime(context),
          ),
        ),
      ],
    );
  }
}

class _PickerChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickerChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentPurple.withValues(alpha: 0.14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.accentPurple.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: AppColors.accentPurple),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One platform in a schedule: on/off plus its own day and time.
class ScheduleSlot {
  final String platform;
  final bool enabled;
  final DateTime when;

  const ScheduleSlot({
    required this.platform,
    required this.enabled,
    required this.when,
  });

  ScheduleSlot copyWith({bool? enabled, DateTime? when}) {
    return ScheduleSlot(
      platform: platform,
      enabled: enabled ?? this.enabled,
      when: when ?? this.when,
    );
  }
}

/// Copies the first turned-on platform's day and time to every platform.
List<ScheduleSlot> sameTimeForAll(List<ScheduleSlot> slots) {
  final active = slots.where((s) => s.enabled).toList();
  if (active.isEmpty) return slots;
  final when = active.first.when;
  return [for (final s in slots) s.copyWith(when: when)];
}

/// A card per platform, each with its own switch, day and time.
class ScheduleSlotList extends StatelessWidget {
  final List<ScheduleSlot> slots;
  final ValueChanged<List<ScheduleSlot>> onChanged;

  const ScheduleSlotList({
    super.key,
    required this.slots,
    required this.onChanged,
  });

  void _replace(int index, ScheduleSlot slot) {
    final next = List<ScheduleSlot>.of(slots);
    next[index] = slot;
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < slots.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(14, 6, 8, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      PlatformDot(slots[i].platform),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          platformLabel(slots[i].platform),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      AppSwitch(
                        value: slots[i].enabled,
                        onChanged: (on) =>
                            _replace(i, slots[i].copyWith(enabled: on)),
                      ),
                    ],
                  ),
                  if (slots[i].enabled)
                    Padding(
                      padding: const EdgeInsets.only(right: 6, top: 2),
                      child: DateTimeButtons(
                        value: slots[i].when,
                        onChanged: (when) =>
                            _replace(i, slots[i].copyWith(when: when)),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

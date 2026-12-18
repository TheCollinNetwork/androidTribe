import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/dashboard_models.dart';
import '../../services/schedule_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/platform_colors.dart';
import '../../utils/date_format.dart';
import '../../utils/schedule_copy.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/app_input.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/schedule_pickers.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/section_label.dart';
import '../../security/redaction.dart';

const Color _amber = Color(0xFFFFB020);

/// Bottom sheet for setting reminders for new posts on a day: type a
/// caption, then give each platform its own day and time.
Future<void> showAddScheduledPosts(
  BuildContext context, {
  required ScheduleController controller,
  required List<String> platforms,
  required DateTime day,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _SheetFrame(
      child: _AddSheet(controller: controller, platforms: platforms, day: day),
    ),
  );
}

/// Bottom sheet for changing, copying, sharing or deleting a scheduled post.
Future<void> showEditScheduledPost(
  BuildContext context, {
  required ScheduleController controller,
  required List<String> platforms,
  required ScheduledPost post,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _SheetFrame(
      child: _EditSheet(controller: controller, platforms: platforms, post: post),
    ),
  );
}

/// Drag handle, keyboard-aware padding and scrolling shared by both sheets.
class _SheetFrame extends StatelessWidget {
  final Widget child;

  const _SheetFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add
// ---------------------------------------------------------------------------

class _AddSheet extends StatefulWidget {
  final ScheduleController controller;
  final List<String> platforms;
  final DateTime day;

  const _AddSheet({
    required this.controller,
    required this.platforms,
    required this.day,
  });

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _caption = TextEditingController();
  late List<ScheduleSlot> _slots;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final when = defaultScheduleTime(widget.day);
    _slots = [
      for (final p in widget.platforms)
        ScheduleSlot(platform: p, enabled: true, when: when),
    ];
    _caption.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  List<ScheduleSlot> get _active => _slots.where((s) => s.enabled).toList();

  bool get _hasPast => _active.any((s) => !s.when.isAfter(DateTime.now()));

  bool get _canSave =>
      !_saving &&
      _caption.text.trim().isNotEmpty &&
      _active.isNotEmpty &&
      !_hasPast;

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final caption = _caption.text.trim();
    final posts = [
      for (final s in _active)
        ScheduledPost.create(platform: s.platform, caption: caption, time: s.when),
    ];

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.add(posts);
      final remindersOn = await widget.controller.remindersOn();
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(scheduledMessage(posts.length, remindersOn))),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save: ${safeMessage(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _active.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenTitle('Set a reminder'),
        const SizedBox(height: 6),
        const Text(
          scheduleExplainer,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('Caption'),
        const SizedBox(height: 10),
        TextField(
          controller: _caption,
          minLines: 3,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(color: Colors.white),
          decoration: appFieldDecoration(hint: 'What do you want to say?'),
        ),
        const SizedBox(height: 18),
        const SectionLabel('When'),
        const SizedBox(height: 10),
        ScheduleSlotList(
          slots: _slots,
          onChanged: (slots) => setState(() => _slots = slots),
        ),
        if (count > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _slots = sameTimeForAll(_slots)),
              child: const Text('Use the same time for all'),
            ),
          ),
        if (_hasPast)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Pick a time in the future for every platform that is turned on.',
              style: TextStyle(color: _amber, fontSize: 12, height: 1.4),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.gradientStart, fontSize: 12.5),
            ),
          ),
        const SizedBox(height: 6),
        GradientButton(
          label: scheduleButtonLabel(count),
          loading: _saving,
          onPressed: _canSave ? _save : null,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Edit
// ---------------------------------------------------------------------------

class _EditSheet extends StatefulWidget {
  final ScheduleController controller;
  final List<String> platforms;
  final ScheduledPost post;

  const _EditSheet({
    required this.controller,
    required this.platforms,
    required this.post,
  });

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final TextEditingController _caption =
      TextEditingController(text: widget.post.caption);
  late String _platform = widget.post.platform;
  late DateTime _when = widget.post.time;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  List<String> get _platformOptions {
    final options = List<String>.of(widget.platforms);
    if (!options.contains(widget.post.platform)) options.add(widget.post.platform);
    return options;
  }

  Future<void> _save() async {
    final caption = _caption.text.trim();
    if (caption.isEmpty) {
      setState(() => _error = "The caption can't be empty.");
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.update(
        widget.post.copyWith(platform: _platform, caption: caption, time: _when),
      );
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Changes saved.')));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not save: ${safeMessage(e)}';
      });
    }
  }

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this reminder?'),
        content: Text(
          'The saved post and its reminder for ${platformLabel(widget.post.platform)} on ${formatDay(widget.post.time)} will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.remove(widget.post.id);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Reminder deleted.')));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not delete: ${safeMessage(e)}';
      });
    }
  }

  Future<void> _copy() async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _caption.text.trim()));
    messenger.showSnackBar(
      const SnackBar(content: Text('Caption copied. Paste it into your post.')),
    );
  }

  Future<void> _share() async {
    try {
      await SharePlus.instance.share(ShareParams(text: _caption.text.trim()));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not open the share sheet: ${safeMessage(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final passed = !_when.isAfter(DateTime.now());
    final overX =
        platformLabel(_platform) == 'X' && _caption.text.trim().length > 280;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenTitle('Scheduled post'),
        const SizedBox(height: 16),
        const SectionLabel('Platform'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in _platformOptions)
              PillChip(
                label: platformLabel(p),
                selected: p == _platform,
                onTap: () => setState(() => _platform = p),
              ),
          ],
        ),
        const SizedBox(height: 18),
        const SectionLabel('Remind me at'),
        const SizedBox(height: 10),
        DateTimeButtons(
          value: _when,
          onChanged: (when) => setState(() => _when = when),
        ),
        if (passed)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'This time has passed. Copy or share the caption to post it now, or pick a new time.',
              style: TextStyle(color: _amber, fontSize: 12, height: 1.4),
            ),
          ),
        const SizedBox(height: 18),
        const SectionLabel('Caption'),
        const SizedBox(height: 10),
        TextField(
          controller: _caption,
          minLines: 3,
          maxLines: 8,
          onChanged: (_) => setState(() {}),
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(color: Colors.white, height: 1.4),
          decoration: appFieldDecoration(hint: 'Caption'),
        ),
        if (overX)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Heads up: X limits posts to 280 characters (longer with some plans).',
              style: TextStyle(color: _amber, fontSize: 12, height: 1.4),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.gradientStart, fontSize: 12.5),
            ),
          ),
        const SizedBox(height: 16),
        GradientButton(
          label: 'Save changes',
          loading: _busy,
          onPressed: _busy ? null : _save,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Copy caption',
                icon: Icons.copy,
                onPressed: _busy ? null : _copy,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SecondaryButton(
                label: 'Share...',
                icon: Icons.share,
                onPressed: _busy ? null : _share,
              ),
            ),
          ],
        ),
        Center(
          child: TextButton(
            onPressed: _busy ? null : _delete,
            child: const Text(
              'Delete reminder',
              style: TextStyle(color: AppColors.gradientStart),
            ),
          ),
        ),
      ],
    );
  }
}

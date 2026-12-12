import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../utils/schedule_copy.dart';

import '../../models/dashboard_models.dart';
import '../../models/onboarding_data.dart';
import '../../models/llm_types.dart';
import '../../services/post_generator.dart';
import '../../services/schedule_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/platform_colors.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_switch.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/platform_dot.dart';
import '../../widgets/screen_title.dart';
import '../../utils/date_format.dart';
import '../../utils/platforms.dart';
import '../../widgets/schedule_pickers.dart';
import '../../widgets/section_label.dart';
import '../../security/redaction.dart';

enum _CreateStep { idea, review, hashtags, publish, export, schedule }

class CreateTab extends StatefulWidget {
  final OnboardingData profile;
  final PostGenerator generator;

  /// Whether an API key is saved for the active AI provider.
  final bool hasKey;

  /// Opens the "Add your key" screen.
  final VoidCallback onOpenKeys;

  /// Saved scheduled posts (shared with Calendar and the Dashboard).
  final ScheduleController schedule;

  /// Jumps to the Calendar tab on the given day.
  final ValueChanged<DateTime> onViewCalendar;

  const CreateTab({
    super.key,
    required this.profile,
    required this.generator,
    required this.hasKey,
    required this.onOpenKeys,
    required this.schedule,
    required this.onViewCalendar,
  });

  @override
  State<CreateTab> createState() => _CreateTabState();
}

class _CreateTabState extends State<CreateTab> {
  final _ideaController = TextEditingController();
  final _postController = TextEditingController();

  _CreateStep _step = _CreateStep.idea;
  bool _generating = false;
  bool _suggesting = false;
  bool _scheduling = false;
  List<ScheduleSlot> _slots = [];

  List<String> _hashtags = [];
  final Set<String> _selectedTags = {};

  late final List<String> _platforms;
  late final Map<String, bool> _platformEnabled;

  @override
  void initState() {
    super.initState();
    _platforms = orderedPlatforms(widget.profile.selectedPlatforms);
    _platformEnabled = {for (final p in _platforms) p: true};
    // Rebuild as the user types so the Generate button enables/disables.
    _ideaController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ideaController.dispose();
    _postController.dispose();
    super.dispose();
  }


  void _showError(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
          action: (actionLabel != null && onAction != null)
              ? SnackBarAction(label: actionLabel, onPressed: onAction)
              : null,
        ),
      );
  }

  Future<void> _generate() async {
    final idea = _ideaController.text.trim();
    if (idea.isEmpty || _generating) return;

    setState(() => _generating = true);
    try {
      final post = await widget.generator.generate(
        idea: idea,
        profile: widget.profile,
      );
      if (!mounted) return;
      setState(() {
        _postController.text = post;
        _generating = false;
        _step = _CreateStep.review;
      });
    } on MissingKeyException catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      _showError(e.message, actionLabel: 'Add key', onAction: widget.onOpenKeys);
    } on LlmException catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      _showError(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      _showError('Could not generate a post: ${safeMessage(e)}');
    }
  }

  Future<List<String>> _loadHashtags() async {
    try {
      return await widget.generator.suggestHashtags(
        idea: _ideaController.text,
        post: _postController.text,
        profile: widget.profile,
      );
    } catch (_) {
      return fallbackHashtags(widget.profile);
    }
  }

  Future<void> _goToHashtags() async {
    if (_suggesting) return;
    setState(() => _suggesting = true);
    final tags = await _loadHashtags();
    if (!mounted) return;
    setState(() {
      _hashtags = tags;
      _selectedTags
        ..clear()
        ..addAll(tags);
      _suggesting = false;
      _step = _CreateStep.hashtags;
    });
  }

  void _addHashtags() {
    final tags = _hashtags.where(_selectedTags.contains).join(' ');
    if (tags.isNotEmpty) {
      final text = _postController.text.trimRight();
      _postController.text = '$text\n\n$tags';
    }
    setState(() => _step = _CreateStep.publish);
  }

  void _back() {
    setState(() {
      switch (_step) {
        case _CreateStep.idea:
          break;
        case _CreateStep.review:
          _step = _CreateStep.idea;
        case _CreateStep.hashtags:
          _step = _CreateStep.review;
        case _CreateStep.publish:
          _step = _CreateStep.hashtags;
        case _CreateStep.export:
          _step = _CreateStep.publish;
        case _CreateStep.schedule:
          _step = _CreateStep.publish;
      }
    });
  }

  void _startOver() {
    _ideaController.clear();
    _postController.clear();
    setState(() => _step = _CreateStep.idea);
  }

  Future<void> _copyCaption() async {
    await Clipboard.setData(ClipboardData(text: _postController.text.trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Caption copied. Paste it into your post.')),
      );
  }

  Future<void> _shareCaption() async {
    try {
      await SharePlus.instance.share(
        ShareParams(text: _postController.text.trim()),
      );
    } catch (e) {
      if (!mounted) return;
      _showError('Could not open the share sheet: ${safeMessage(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget content = switch (_step) {
      _CreateStep.idea => _buildIdea(),
      _CreateStep.review => _buildReview(),
      _CreateStep.hashtags => _buildHashtags(),
      _CreateStep.publish => _buildPublish(),
      _CreateStep.export => _buildExport(),
      _CreateStep.schedule => _buildSchedule(),
    };

    return SingleChildScrollView(
      primary: false,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: KeyedSubtree(key: ValueKey(_step), child: content),
      ),
    );
  }

  // ---- Step 1: idea ------------------------------------------------------

  Widget _buildIdea() {
    final canGenerate = _ideaController.text.trim().isNotEmpty && !_generating;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenTitle('New post'),
        const SizedBox(height: 20),
        if (!widget.hasKey) ...[
          AppCard(
            borderColor: AppColors.accentPurple.withValues(alpha: 0.6),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Add your own AI key to generate posts.',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenKeys,
                  child: const Text('Add key'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        const SectionLabel('Writing for'),
        const SizedBox(height: 10),
        TextField(
          controller: _ideaController,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(color: Colors.white),
          decoration: appFieldDecoration(hint: 'What do you want to post about?'),
        ),
        const SizedBox(height: 14),
        GradientButton(
          label: 'Generate',
          icon: Icons.auto_awesome,
          loading: _generating,
          onPressed: canGenerate ? _generate : null,
        ),
        const SizedBox(height: 22),
        const SectionLabel('Will post to'),
        const SizedBox(height: 10),
        _platformSummary(_platforms),
      ],
    );
  }

  Widget _platformSummary(List<String> platforms) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final p in platforms)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlatformDot(p, size: 10),
              const SizedBox(width: 6),
              Text(
                platformLabel(p),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
      ],
    );
  }

  // ---- Step 2: review / edit / regenerate -------------------------------

  Widget _buildReview() {
    final busy = _generating || _suggesting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenTitle('New post'),
        const SizedBox(height: 20),
        const SectionLabel(
          'Your post',
          trailing: Text(
            '✓ draft ready',
            style: TextStyle(color: AppColors.success, fontSize: 11),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _postController,
          minLines: 6,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(color: Colors.white, height: 1.4),
          decoration: appFieldDecoration(hint: 'Your post'),
        ),
        const SizedBox(height: 6),
        const Text(
          'Not quite right? Edit it above or tap Regenerate.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: _generating ? 'Working...' : 'Regenerate',
                icon: Icons.refresh,
                onPressed: busy ? null : _generate,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GradientButton(
                label: 'Looks great',
                loading: _suggesting,
                onPressed: busy ? null : _goToHashtags,
              ),
            ),
          ],
        ),
        _textButton('Back', _back),
      ],
    );
  }

  // ---- Step 3: hashtags -------------------------------------------------

  Widget _buildHashtags() {
    final count = _selectedTags.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenTitle('New post'),
        const SizedBox(height: 20),
        const SectionLabel('Your post'),
        const SizedBox(height: 10),
        AppCard(
          child: SizedBox(
            width: double.infinity,
            child: Text(
              _postController.text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const SectionLabel('Suggested hashtags'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tag in _hashtags)
              PillChip(
                label: tag,
                selected: _selectedTags.contains(tag),
                onTap: () => setState(() {
                  if (!_selectedTags.remove(tag)) _selectedTags.add(tag);
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        GradientButton(
          label: count == _hashtags.length
              ? 'Add all hashtags'
              : 'Add $count hashtags',
          onPressed: count == 0 ? null : _addHashtags,
        ),
        _textButton(
          'Skip hashtags',
          () => setState(() => _step = _CreateStep.publish),
        ),
        _textButton('Back', _back),
      ],
    );
  }

  // ---- Step 4: choose platforms -----------------------------------------

  Widget _buildPublish() {
    final count = _platformEnabled.values.where((on) => on).length;
    final plural = count == 1 ? '' : 's';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenTitle('New post'),
        const SizedBox(height: 20),
        const SectionLabel('Post to'),
        const SizedBox(height: 10),
        for (final p in _platforms)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                children: [
                  PlatformDot(p),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      platformLabel(p),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  AppSwitch(
                    value: _platformEnabled[p] ?? false,
                    onChanged: (on) => setState(() => _platformEnabled[p] = on),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        GradientButton(
          label: count == 0
              ? 'Choose a platform'
              : 'Share to $count platform$plural',
          onPressed: count == 0
              ? null
              : () => setState(() => _step = _CreateStep.export),
        ),
        _textButton('or Set a reminder for later', _startScheduling),
        _textButton('Back', _back),
      ],
    );
  }

  // ---- Step 5: export ---------------------------------------------------

  Widget _buildExport() {
    final text = _postController.text.trim();
    final selected =
        _platforms.where((p) => _platformEnabled[p] ?? false).toList();
    final overX = selected.any((p) => platformLabel(p) == 'X') &&
        text.length > 280;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenTitle('Share your post'),
        const SizedBox(height: 6),
        const Text(
          "Direct posting to your accounts isn't connected yet. Copy the caption or send it to an app, then finish the post there.",
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        const SectionLabel('Your post'),
        const SizedBox(height: 10),
        AppCard(
          child: SizedBox(
            width: double.infinity,
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ),
        if (overX) ...[
          const SizedBox(height: 8),
          Text(
            'Heads up: X limits posts to 280 characters (longer with some plans). Yours is ${text.length}.',
            style: const TextStyle(
              color: Color(0xFFFFB020),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 18),
        const SectionLabel('Going to'),
        const SizedBox(height: 10),
        _platformSummary(selected),
        const SizedBox(height: 20),
        GradientButton(
          label: 'Copy caption',
          icon: Icons.copy,
          onPressed: text.isEmpty ? null : _copyCaption,
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: 'Share...',
          icon: Icons.share,
          onPressed: text.isEmpty ? null : _shareCaption,
        ),
        _textButton('Done. Start a new post', _startOver),
        _textButton('Back', _back),
      ],
    );
  }

  // ---- Step 6: schedule -------------------------------------------------

  void _startScheduling() {
    final now = DateTime.now();
    final when = defaultScheduleTime(DateTime(now.year, now.month, now.day + 1));
    setState(() {
      _slots = [
        for (final p in _platforms)
          ScheduleSlot(
            platform: p,
            enabled: _platformEnabled[p] ?? false,
            when: when,
          ),
      ];
      _step = _CreateStep.schedule;
    });
  }

  Future<void> _scheduleAll() async {
    final caption = _postController.text.trim();
    final active = _slots.where((s) => s.enabled).toList();
    if (caption.isEmpty || active.isEmpty || _scheduling) return;

    final remindersOn = await widget.schedule.remindersOn();
      
      

    setState(() => _scheduling = true);
    try {
      final posts = [
        for (final s in active)
          ScheduledPost.create(platform: s.platform, caption: caption, time: s.when),
      ];
      await widget.schedule.add(posts);
      if (!mounted) return;

      final earliest = posts
          .map((p) => p.time)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      final count = posts.length;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(scheduledMessage(count, remindersOn)),
            action: SnackBarAction(
              label: 'View calendar',
              onPressed: () => widget.onViewCalendar(earliest),
            ),
          ),
        );

      _ideaController.clear();
      _postController.clear();
      setState(() {
        _scheduling = false;
        _step = _CreateStep.idea;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _scheduling = false);
      _showError('Could not save the schedule: ${safeMessage(e)}');
    }
  }

  Widget _buildSchedule() {
    final text = _postController.text.trim();
    final active = _slots.where((s) => s.enabled).toList();
    final count = active.length;
    final hasPast = active.any((s) => !s.when.isAfter(DateTime.now()));
    final overX = active.any((s) => platformLabel(s.platform) == 'X') &&
        text.length > 280;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
                const ScreenTitle('Set a reminder'),
        const SizedBox(height: 6),
        const Text(
          'Pick a day and time for each platform. $scheduleExplainer',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        const SectionLabel('Your post'),
        const SizedBox(height: 10),
        AppCard(
          child: SizedBox(
            width: double.infinity,
            child: Text(
              text,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
            ),
          ),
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
        if (hasPast)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Pick a time in the future for every platform that is turned on.',
              style: TextStyle(color: Color(0xFFFFB020), fontSize: 12, height: 1.4),
            ),
          ),
        if (overX)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Heads up: X limits posts to 280 characters (longer with some plans). Yours is ${text.length}.',
              style: const TextStyle(color: Color(0xFFFFB020), fontSize: 12, height: 1.4),
            ),
          ),
        const SizedBox(height: 6),
        GradientButton(
          label: count == 0
              ? 'Choose a platform'
              : count == 1
                  ? 'Schedule 1 post'
                  : 'Schedule $count posts',
          loading: _scheduling,
          onPressed: (count == 0 || hasPast || _scheduling) ? null : _scheduleAll,
        ),
        _textButton('Back', _back),
      ],
    );
  }

  Widget _textButton(String label, VoidCallback onPressed) {
    return Center(
      child: TextButton(
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

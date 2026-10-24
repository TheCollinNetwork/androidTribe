import 'package:flutter/material.dart';

import '../../models/onboarding_data.dart';
import '../../services/post_generator.dart';
import '../../theme/app_colors.dart';
import '../../theme/platform_colors.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_switch.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/platform_dot.dart';
import '../../widgets/screen_title.dart';
import '../../widgets/section_label.dart';

enum _CreateStep { idea, review, hashtags, publish }

class CreateTab extends StatefulWidget {
  final OnboardingData profile;
  final PostGenerator generator;

  const CreateTab({super.key, required this.profile, required this.generator});

  @override
  State<CreateTab> createState() => _CreateTabState();
}

class _CreateTabState extends State<CreateTab> {
  final _ideaController = TextEditingController();
  final _postController = TextEditingController();

  _CreateStep _step = _CreateStep.idea;
  bool _generating = false;

  List<String> _hashtags = [];
  final Set<String> _selectedTags = {};

  late final List<String> _platforms;
  late final Map<String, bool> _platformEnabled;

  @override
  void initState() {
    super.initState();
    _platforms = _orderedPlatforms(widget.profile.selectedPlatforms);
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

  /// Keep a stable, familiar order; fall back to a default set if the
  /// user somehow has none selected.
  List<String> _orderedPlatforms(Set<String> selected) {
    const known = [
      'Instagram',
      'TikTok',
      'X / Twitter',
      'YouTube',
      'Facebook',
      'Threads',
    ];
    final list = known.where(selected.contains).toList();
    list.addAll(selected.where((p) => !known.contains(p)));
    return list.isEmpty
        ? ['Instagram', 'TikTok', 'X / Twitter', 'YouTube']
        : list;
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
    } catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not generate a post: $e')),
      );
    }
  }

  void _goToHashtags() {
    final tags = widget.generator.suggestHashtags(
      idea: _ideaController.text,
      profile: widget.profile,
    );
    setState(() {
      _hashtags = tags;
      _selectedTags
        ..clear()
        ..addAll(tags);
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
      }
    });
  }

  /// There's no publishing backend yet, so finishing the flow just tells
  /// the user that and resets the screen.
  void _finish(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    _ideaController.clear();
    _postController.clear();
    setState(() => _step = _CreateStep.idea);
  }

  @override
  Widget build(BuildContext context) {
    final Widget content = switch (_step) {
      _CreateStep.idea => _buildIdea(),
      _CreateStep.review => _buildReview(),
      _CreateStep.hashtags => _buildHashtags(),
      _CreateStep.publish => _buildPublish(),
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
        const SectionLabel('Your idea'),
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
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final p in _platforms)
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
        ),
      ],
    );
  }

  // ---- Step 2: review / edit / regenerate -------------------------------

  Widget _buildReview() {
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
                onPressed: _generating ? null : _generate,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GradientButton(
                label: 'Looks great',
                onPressed: _generating ? null : _goToHashtags,
              ),
            ),
          ],
        ),
        _backButton(),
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
        Center(
          child: TextButton(
            onPressed: () => setState(() => _step = _CreateStep.publish),
            child: const Text(
              'Skip hashtags',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
        _backButton(),
      ],
    );
  }

  // ---- Step 4: choose platforms, post or schedule ------------------------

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
          label: count == 0 ? 'Choose a platform' : 'Post to $count platform$plural',
          onPressed: count == 0
              ? null
              : () => _finish(
                    "Demo only: this would post to $count platform$plural. "
                    "Publishing isn't connected yet.",
                  ),
        ),
        Center(
          child: TextButton(
            onPressed: () => _finish(
              "Demo only: scheduling isn't connected yet.",
            ),
            child: const Text(
              'or Schedule to post later',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
        _backButton(),
      ],
    );
  }

  Widget _backButton() {
    return Center(
      child: TextButton(
        onPressed: _back,
        child: const Text(
          'Back',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

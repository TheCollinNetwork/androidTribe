import 'package:flutter/material.dart';

import '../../models/onboarding_data.dart';
import '../../repositories/onboarding_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/action_buttons.dart';
import '../../widgets/app_input.dart';
import '../../widgets/gradient_header.dart';
import '../../security/redaction.dart';

const String _headerTitle = 'TribeBuilder';

class OnboardingScreen extends StatefulWidget {
  final OnboardingRepository repository;
  final void Function(OnboardingData data) onComplete;

  const OnboardingScreen({
    super.key,
    required this.repository,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final OnboardingData _data = OnboardingData();
  int _currentPage = 0;
  bool _isSaving = false;

  static const int _totalPages = 4;
  static const List<String> _stepLabels = ['Name', 'Style', 'Platforms', 'AI'];

  final _nameController = TextEditingController();
  final _referencesController = TextEditingController();

  final List<String> _platforms = [
    'Instagram',
    'X / Twitter',
    'TikTok',
    'YouTube',
    'Facebook',
    'Threads',
  ];

  final List<_LlmOption> _llmOptions = const [
    _LlmOption('Claude', Color(0xFFB45CFF)),
    _LlmOption('ChatGPT', Color(0xFF10A37F)),
    _LlmOption('Gemini', Color(0xFF4285F4)),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _referencesController.dispose();
    super.dispose();
  }

  bool get _canGoNext {
    switch (_currentPage) {
      case 0:
        return _nameController.text.trim().isNotEmpty;
      case 1:
        return _referencesController.text.trim().isNotEmpty;
      case 2:
        return _data.selectedPlatforms.isNotEmpty;
      case 3:
        return _data.selectedLlm != null;
      default:
        return false;
    }
  }

  Future<void> _goNext() async {
    if (!_canGoNext || _isSaving) return;

    _data.stageName = _nameController.text.trim();
    _data.writingStyleReferences = _referencesController.text.trim();

    if (_currentPage == _totalPages - 1) {
      setState(() => _isSaving = true);
      try {
        await widget.repository.save(_data);
        widget.onComplete(_data);
      } catch (e) {
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save: ${safeMessage(e)}')),
          );
        }
      }
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _goBack() {
    if (_currentPage == 0 || _isSaving) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            GradientHeader(
              title: _headerTitle,
              onBack: _currentPage > 0 ? _goBack : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: _StepIndicator(labels: _stepLabels, currentIndex: _currentPage),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  _ArtistNamePage(controller: _nameController, onChanged: () => setState(() {})),
                  _WritingStylePage(controller: _referencesController, onChanged: () => setState(() {})),
                  _SocialPlatformsPage(
                    platforms: _platforms,
                    selected: _data.selectedPlatforms,
                    onToggle: (platform) => setState(() {
                      _data.selectedPlatforms.contains(platform)
                          ? _data.selectedPlatforms.remove(platform)
                          : _data.selectedPlatforms.add(platform);
                    }),
                  ),
                  _LlmChoicePage(
                    options: _llmOptions,
                    selected: _data.selectedLlm,
                    onSelect: (llm) => setState(() => _data.selectedLlm = llm),
                  ),
                ],
              ),
            ),
            _buildNavButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButtons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Row(
        children: [
          if (_currentPage > 0) ...[
            TextButton(
              onPressed: _isSaving ? null : _goBack,
              child: const Text('Back', style: TextStyle(color: AppColors.textSecondary)),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: GradientButton(
              label: _currentPage == _totalPages - 1 ? 'Get Started' : 'Next',
              onPressed: _canGoNext && !_isSaving ? _goNext : null,
              loading: _isSaving,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dot-and-line step progress indicator with labels underneath,
/// matching the Voice / Tone / Phrase / Save pattern from the video.
class _StepIndicator extends StatelessWidget {
  final List<String> labels;
  final int currentIndex;

  const _StepIndicator({required this.labels, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < labels.length; i++) {
      final isDone = i < currentIndex;
      final isCurrent = i == currentIndex;

      children.add(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (isDone || isCurrent) ? AppColors.accentPurple : Colors.transparent,
                border: Border.all(
                  color: (isDone || isCurrent) ? AppColors.accentPurple : AppColors.surfaceBorder,
                  width: 1.5,
                ),
              ),
              child: isDone ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
            const SizedBox(height: 6),
            Text(
              labels[i],
              style: TextStyle(
                fontSize: 11,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                color: isCurrent ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );

      if (i != labels.length - 1) {
        children.add(
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Container(
                height: 2,
                color: i < currentIndex ? AppColors.accentPurple : AppColors.surfaceBorder,
              ),
            ),
          ),
        );
      }
    }

    return Row(children: children);
  }
}

/// Shared layout for each step: purple overline label with underline
/// accent, title, subtitle, then the page's content.
class _PageScaffold extends StatelessWidget {
  final String overline;
  final String title;
  final String subtitle;
  final Widget child;

  const _PageScaffold({
    required this.overline,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            overline.toUpperCase(),
            style: const TextStyle(
              color: AppColors.accentPurple,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Container(width: 28, height: 3, color: AppColors.accentPurple),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5, height: 1.4)),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );
  }
}

class _ArtistNamePage extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _ArtistNamePage({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
        return _PageScaffold(
      overline: 'Your Platforms',
      title: 'Which platforms do they use?',
      subtitle: 'Pick where you post. We\'ll write for each one, and you copy or share the result. Select all that apply.',
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        autofocus: true,
        style: const TextStyle(color: Colors.white),
        textCapitalization: TextCapitalization.words,
        decoration: appFieldDecoration(hint: 'Stage name'),
      ),
    );
  }
}

class _WritingStylePage extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _WritingStylePage({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      overline: 'Voice / Writing Style',
      title: 'How does the artist write?',
      subtitle: 'Paste sample lyrics, captions, or links to past work so we can match the voice.',
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        maxLines: 8,
        style: const TextStyle(color: Colors.white),
        decoration: appFieldDecoration(hint: 'Describe who you are and how you sound...'),
      ),
    );
  }
}

class _SocialPlatformsPage extends StatelessWidget {
  final List<String> platforms;
  final Set<String> selected;
  final void Function(String) onToggle;

  const _SocialPlatformsPage({
    required this.platforms,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      overline: 'Connect Platforms',
      title: 'Which platforms do they use?',
      subtitle: 'Link accounts to post directly. Select all that apply.',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: platforms.map((platform) {
          final isSelected = selected.contains(platform);
          return GestureDetector(
            onTap: () => onToggle(platform),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accentPurple.withValues(alpha: 0.22) : Colors.transparent,
                border: Border.all(
                  color: isSelected ? AppColors.accentPurple : AppColors.surfaceBorder,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSelected) ...[
                    const Icon(Icons.check, size: 14, color: AppColors.accentPurple),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    platform,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _LlmOption {
  final String name;
  final Color color;
  const _LlmOption(this.name, this.color);
}

class _LlmChoicePage extends StatelessWidget {
  final List<_LlmOption> options;
  final String? selected;
  final void Function(String) onSelect;

  const _LlmChoicePage({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      overline: 'Choose Your AI',
      title: 'Which LLM would you like to use?',
      subtitle: 'This powers AI content creation. You bring your own API key and add it after setup. You can change this later.',
      child: Column(
        children: options.map((option) {
          final isSelected = selected == option.name;
          return GestureDetector(
            onTap: () => onSelect(option.name),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColors.accentPurple : AppColors.surfaceBorder,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: option.color,
                    radius: 16,
                    child: Text(
                      option.name.substring(0, 1),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      option.name,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ),
                  Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color: isSelected ? AppColors.accentPurple : AppColors.surfaceBorder,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

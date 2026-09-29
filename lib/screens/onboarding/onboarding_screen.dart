import 'package:flutter/material.dart';

import '../../models/onboarding_data.dart';
import '../../repositories/onboarding_repository.dart';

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

  final List<String> _llmOptions = [
    'Claude',
    'GPT-4',
    'Gemini',
    'Llama',
    'Other',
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

    _data.artistName = _nameController.text.trim();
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
            SnackBar(content: Text('Could not save: $e')),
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
      body: SafeArea(
        child: Column(
          children: [
            _buildProgressBar(),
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

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Row(
        children: List.generate(_totalPages, (i) {
          final active = i <= _currentPage;
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i == _totalPages - 1 ? 0 : 6),
              height: 4,
              decoration: BoxDecoration(
                color: active
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNavButtons() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          if (_currentPage > 0)
            TextButton(
              onPressed: _isSaving ? null : _goBack,
              child: const Text('Back'),
            ),
          const Spacer(),
          FilledButton(
            onPressed: _canGoNext && !_isSaving ? _goNext : null,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_currentPage == _totalPages - 1 ? 'Get Started' : 'Next'),
          ),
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
      title: "What's the artist's name?",
      subtitle: "We'll use this to personalize everything going forward.",
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          hintText: 'Artist name',
          border: OutlineInputBorder(),
        ),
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
      title: 'How does the artist write?',
      subtitle:
          'Paste sample lyrics, captions, or links to past work so we can match the voice.',
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        maxLines: 8,
        decoration: const InputDecoration(
          hintText: 'Paste references or examples here...',
          border: OutlineInputBorder(),
          alignLabelWithHint: true,
        ),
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
      title: 'Which platforms do they use?',
      subtitle: 'Select all that apply.',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: platforms.map((platform) {
          final isSelected = selected.contains(platform);
          return FilterChip(
            label: Text(platform),
            selected: isSelected,
            onSelected: (_) => onToggle(platform),
          );
        }).toList(),
      ),
    );
  }
}

class _LlmChoicePage extends StatelessWidget {
  final List<String> options;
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
      title: 'Which LLM would you like to use?',
      subtitle: 'You can change this later in settings.',
      child: Column(
        children: options.map((option) {
          final isSelected = selected == option;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: isSelected
                ? Theme.of(context).colorScheme.primaryContainer
                : null,
            child: ListTile(
              title: Text(option),
              trailing: isSelected ? const Icon(Icons.check_circle) : null,
              onTap: () => onSelect(option),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Shared layout wrapper so every step has consistent spacing/typography.
class _PageScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _PageScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }
}

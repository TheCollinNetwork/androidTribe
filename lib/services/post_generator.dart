import '../models/onboarding_data.dart';

/// Turns a post idea into a draft caption + hashtag suggestions.
///
/// The Create tab only talks to this interface. Today it's backed by
/// [StubPostGenerator]; when the "Add your key" step exists, write an
/// LLM-backed implementation (using the provider the user picked in
/// onboarding) and pass it to DashboardShell instead.
abstract class PostGenerator {
  Future<String> generate({
    required String idea,
    required OnboardingData profile,
  });

  List<String> suggestHashtags({
    required String idea,
    required OnboardingData profile,
  });
}

/// PLACEHOLDER - does not call any AI. It echoes the idea back with a
/// canned closing line so the Create flow can be tried end to end.
class StubPostGenerator implements PostGenerator {
  int _calls = 0;

  static const List<String> _closers = [
    'Turn it up and tell me what you feel.',
    'Thank you for being part of this. It means everything.',
    'Tell me your favorite line when you hear it.',
  ];

  @override
  Future<String> generate({
    required String idea,
    required OnboardingData profile,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final closer = _closers[_calls % _closers.length];
    _calls++;
    return '${idea.trim()}\n\n$closer';
  }

  @override
  List<String> suggestHashtags({
    required String idea,
    required OnboardingData profile,
  }) {
    final handle = profile.stageName.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    return [
      '#NewMusic',
      '#IndieArtist',
      '#OutNow',
      '#NewSingle',
      if (handle.isNotEmpty) '#$handle',
    ];
  }
}

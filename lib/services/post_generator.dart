import '../models/onboarding_data.dart';

/// Turns a post idea into a draft caption + hashtag suggestions.
///
/// The Create tab only talks to this interface. The real implementation is
/// LlmPostGenerator (uses the user's own API key); StubPostGenerator below
/// is an offline stand-in for demos and tests.
abstract class PostGenerator {
  Future<String> generate({
    required String idea,
    required OnboardingData profile,
  });

  Future<List<String>> suggestHashtags({
    required String idea,
    required String post,
    required OnboardingData profile,
  });
}

/// Generic hashtags used when the AI can't suggest any.
List<String> fallbackHashtags(OnboardingData profile) {
  final handle = profile.stageName.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  return [
    '#NewMusic',
    '#IndieArtist',
    '#OutNow',
    '#NewSingle',
    if (handle.isNotEmpty) '#$handle',
  ];
}

/// Does NOT call any AI. Echoes the idea back with a canned closing line.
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
  Future<List<String>> suggestHashtags({
    required String idea,
    required String post,
    required OnboardingData profile,
  }) async {
    return fallbackHashtags(profile);
  }
}

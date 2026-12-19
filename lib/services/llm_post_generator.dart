import '../models/llm_provider.dart';
import '../models/onboarding_data.dart';
import '../models/llm_types.dart';
import '../networking/llm_client.dart';
import 'key_store.dart';
import 'post_generator.dart';

/// Writes posts with the AI provider and API key the user set up.
///
/// The prompt is built from what they told us in onboarding: stage name,
/// writing samples and the platforms they post on.
class LlmPostGenerator implements PostGenerator {
  final KeyStore keyStore;
  final LlmClient client;

  LlmPostGenerator({required this.keyStore, required this.client});

    @override
  Future<String> generate({
    required String idea,
    required OnboardingData profile,
  }) async {
    final config = await _loadConfig(profile);
    final system = _systemPrompt(profile);

    var reply = await client.completeWithFallback(
      provider: config.provider,
      apiKey: config.apiKey,
      models: config.models,
      system: system,
      prompt: _userPrompt(idea),
    );
    var text = _stripQuotes(reply.text);

    // The model sometimes just repeats the idea. Try once more, firmly.
    if (_isEcho(text, idea)) {
      reply = await client.completeWithFallback(
        provider: config.provider,
        apiKey: config.apiKey,
        models: config.models,
        system: system,
        prompt: _userPrompt(idea, retry: true),
      );
      text = _stripQuotes(reply.text);
    }

    if (_isEcho(text, idea)) {
      throw const LlmException(
        'The AI sent your idea back unchanged. Tap Generate to try again.',
      );
    }

    await _rememberModel(config, reply.model);
    return text;
  }

  @override
  Future<List<String>> suggestHashtags({
    required String idea,
    required String post,
    required OnboardingData profile,
  }) async {
    try {
      final config = await _loadConfig(profile);
      final reply = await client.completeWithFallback(
        provider: config.provider,
        apiKey: config.apiKey,
        models: config.models,
        system: 'You suggest hashtags for a musician\'s social media post. '
            'Reply with 5 to 8 hashtags separated by spaces, and nothing else.',
        prompt: 'Post:\n$post',
        maxTokens: 150,
      );
      final tags = RegExp(r'#\w+')
          .allMatches(reply.text)
          .map((m) => m.group(0)!)
          .toSet()
          .take(8)
          .toList();
      if (tags.isNotEmpty) return tags;
    } catch (_) {
      // Hashtags are a nice-to-have; fall back instead of blocking the flow.
    }
    return fallbackHashtags(profile);
  }

  Future<_Config> _loadConfig(OnboardingData profile) async {
    final provider = await resolveProvider(keyStore, profile.selectedLlm);
    final key = (await keyStore.readKey(provider))?.trim() ?? '';
    if (key.isEmpty) {
      throw MissingKeyException(
        'Add your ${provider.displayName} API key to generate posts.',
      );
    }
    final custom = (await keyStore.readModel(provider))?.trim() ?? '';
    return _Config(provider: provider, apiKey: key, customModel: custom);
  }

  /// If we had to move past the first model to find one that works, save
  /// it so the next post doesn't repeat the failed attempts. A model the
  /// user typed themselves is never overwritten.
  Future<void> _rememberModel(_Config config, String workedWith) async {
    if (config.customModel.isNotEmpty) return;
    if (workedWith == config.provider.defaultModel) return;
    try {
      await keyStore.writeModel(config.provider, workedWith);
    } catch (_) {
      // not worth failing the post over
    }
  }

  String _systemPrompt(OnboardingData profile) {
    final stageName = profile.stageName.trim();
    final name = stageName.isEmpty ? 'the artist' : stageName;
    final platforms = profile.selectedPlatforms.join(', ');
    final samples = profile.writingStyleReferences.trim();

    return '''
You write social media posts for a musician whose stage name is $name.

Write in the artist's own voice, matching how they write in the samples below. Sound human and specific. Avoid cliches, corporate language and piles of emojis.

Voice and writing samples from the artist:
${samples.isEmpty ? '(none provided)' : samples}

Rules:
- Reply with the post text only. No introduction, no explanation, no surrounding quotation marks.
- The idea you are given is raw material. Never return it unchanged; always write a new post.
- Do not add hashtags. They are added separately.
- Keep it short enough to work on ${platforms.isEmpty ? 'social media' : platforms}.
''';
  }

  String _stripQuotes(String text) {
    var t = text.trim();
    if (t.length > 1 && t.startsWith('"') && t.endsWith('"')) {
      t = t.substring(1, t.length - 1).trim();
    }
    return t;
  }
}

  String _userPrompt(String idea, {bool retry = false}) {
    final base = 'Here is a rough idea from the artist. It is a note, not the '
        'finished post. Write a NEW, finished social media post based on it, '
        'in the artist\'s voice. Do not repeat the idea word for word.\n\n'
        'Idea:\n${idea.trim()}';
    return retry
        ? '$base\n\nYour last reply just repeated the idea. Rewrite it as a '
            'real post with your own wording.'
        : base;
  }

  String _normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// True when the reply is the idea again, with at most a little added.
  bool _isEcho(String reply, String idea) {
    final r = _normalize(reply);
    final i = _normalize(idea);
    if (i.isEmpty) return false;
    return r == i || (r.contains(i) && r.length < i.length * 1.25);
  }

class _Config {
  final LlmProvider provider;
  final String apiKey;
  final String customModel;

  const _Config({
    required this.provider,
    required this.apiKey,
    required this.customModel,
  });

  /// A model the user typed is used on its own; otherwise try the defaults.
  List<String> get models =>
      customModel.isNotEmpty ? [customModel] : provider.fallbackModels;
}

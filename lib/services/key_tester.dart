import '../models/llm_provider.dart';
import '../models/llm_types.dart';
import '../networking/llm_client.dart';

/// Checks that an API key works, using the same model fallback as real
/// posts. Screens use this instead of talking to the network layer.
class KeyTester {
  final LlmClient _client;

  const KeyTester(this._client);

  /// Sends a tiny test message. [model] may be empty to use the defaults.
  Future<LlmReply> test({
    required LlmProvider provider,
    required String apiKey,
    String model = '',
  }) {
    final typed = model.trim();
    return _client.completeWithFallback(
      provider: provider,
      apiKey: apiKey,
      models: typed.isEmpty ? provider.fallbackModels : [typed],
      system: 'You are a connection test.',
      prompt: 'Reply with the single word OK.',
      maxTokens: 20,
    );
  }
}

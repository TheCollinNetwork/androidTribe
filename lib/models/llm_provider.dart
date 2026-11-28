import 'walkthrough.dart';

/// The AI providers the app can call with a user-supplied ("bring your
/// own") API key.
enum LlmProvider { claude, openai, gemini }

extension LlmProviderInfo on LlmProvider {
  String get displayName => switch (this) {
        LlmProvider.claude => 'Claude',
        LlmProvider.openai => 'ChatGPT',
        LlmProvider.gemini => 'Gemini',
      };

  String get company => switch (this) {
        LlmProvider.claude => 'Anthropic',
        LlmProvider.openai => 'OpenAI',
        LlmProvider.gemini => 'Google',
      };

  /// Models to try, in order, when the user hasn't typed their own.
  ///
  /// Model names change over time, and the OpenAI and Gemini entries could
  /// not be verified when this was written. If the first is rejected as
  /// "not found", the app moves down the list and remembers the first one
  /// that works. Claude's first entry is the current Haiku model.
  List<String> get fallbackModels => switch (this) {
        LlmProvider.claude => const ['claude-haiku-5-5', 'claude-sonnet-5-5'],
        LlmProvider.openai => const [
            'chat-latest',
            'gpt-5-mini',
            'gpt-5',
            'gpt-4o-mini',
          ],
        LlmProvider.gemini => const [
            'gemini-flash-latest',
            'gemini-2.5-flash',
            'gemini-2.0-flash',
          ],
      };

  /// First choice shown as the default on the key screen.
  String get defaultModel => fallbackModels.first;

  String get keyHint => switch (this) {
        LlmProvider.claude => 'sk-ant-...',
        LlmProvider.openai => 'sk-...',
        LlmProvider.gemini => 'AIza...',
      };

  String get consoleUrl => switch (this) {
        LlmProvider.claude => 'https://console.anthropic.com/settings/keys',
        LlmProvider.openai => 'https://platform.openai.com/api-keys',
        LlmProvider.gemini => 'https://aistudio.google.com/apikey',
      };

  /// A step-by-step guide to getting a key. The last step is always
  /// "paste it here".
  List<WalkthroughStep> get walkthrough => switch (this) {
        LlmProvider.claude => const [
            WalkthroughStep(
              'Open the Anthropic Console',
              'Sign in to the Anthropic Console in your browser.',
            ),
            WalkthroughStep(
              'Create a key',
              'Open Settings, then API keys, and tap Create key.',
            ),
            WalkthroughStep(
              'Copy it right away',
              'The key is only shown once. Copy it before you close the page.',
            ),
            WalkthroughStep(
              'Make sure you have credit',
              'Requests fail if the account has no credit.',
            ),
            WalkthroughStep(
              'Paste it here',
              'Go back, paste the key, tap Test key, then Save key.',
            ),
          ],
        LlmProvider.openai => const [
            WalkthroughStep(
              'Open the OpenAI Platform',
              'Sign in to the OpenAI Platform in your browser.',
            ),
            WalkthroughStep(
              'Create a key',
              'Open API keys and tap Create new secret key.',
            ),
            WalkthroughStep(
              'Copy it right away',
              'The key is only shown once. Copy it before you close the page.',
            ),
            WalkthroughStep(
              'Make sure you have credit',
              'Requests fail if the account has no credit.',
            ),
            WalkthroughStep(
              'Paste it here',
              'Go back, paste the key, tap Test key, then Save key.',
            ),
          ],
        LlmProvider.gemini => const [
            WalkthroughStep(
              'Open Google AI Studio',
              'Sign in to Google AI Studio with your Google account.',
            ),
            WalkthroughStep(
              'Create a key',
              'Tap Get API key, then Create API key.',
            ),
            WalkthroughStep(
              'Copy it right away',
              'Copy the key before you close the page.',
            ),
            WalkthroughStep(
              'Know the limits',
              'Free keys have usage limits. Add billing to the project for more.',
            ),
            WalkthroughStep(
              'Paste it here',
              'Go back, paste the key, tap Test key, then Save key.',
            ),
          ],
      };
}

/// Maps the name picked during onboarding to a provider. Returns null for
/// anything we can't call (older saves may contain "Llama" or "Other").
LlmProvider? providerFromOnboarding(String? name) {
  switch (name?.trim().toLowerCase()) {
    case 'claude':
      return LlmProvider.claude;
    case 'chatgpt':
    case 'gpt-4':
    case 'openai':
      return LlmProvider.openai;
    case 'gemini':
      return LlmProvider.gemini;
    default:
      return null;
  }
}

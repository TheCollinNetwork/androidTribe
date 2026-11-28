import '../models/llm_provider.dart';
import '../security/secure_storage.dart';

/// Where API keys (and the provider/model choices that go with them) live.
///
/// Everything here is stored on the device only, in encrypted storage. The
/// rest of the app talks to this interface, so the storage can be swapped
/// without touching screens.
abstract class KeyStore {
  Future<String?> readKey(LlmProvider provider);
  Future<void> writeKey(LlmProvider provider, String key);
  Future<void> deleteKey(LlmProvider provider);

  Future<String?> readModel(LlmProvider provider);
  Future<void> writeModel(LlmProvider provider, String? model);

  Future<LlmProvider?> readActiveProvider();
  Future<void> writeActiveProvider(LlmProvider provider);
}

/// The provider the user last chose, falling back to their onboarding pick,
/// then to Claude.
Future<LlmProvider> resolveProvider(
  KeyStore store,
  String? onboardingChoice,
) async {
  return await store.readActiveProvider() ??
      providerFromOnboarding(onboardingChoice) ??
      LlmProvider.claude;
}

/// Keeps keys in the app's single encrypted store.
class SecureKeyStore implements KeyStore {
  final SecretStorage _storage;

  SecureKeyStore(this._storage);

  static const _activeProviderName = 'llm_active_provider';

  String _keyName(LlmProvider p) => 'llm_key_${p.name}';
  String _modelName(LlmProvider p) => 'llm_model_${p.name}';

  @override
  Future<String?> readKey(LlmProvider provider) =>
      _storage.read(_keyName(provider));

  @override
  Future<void> writeKey(LlmProvider provider, String key) =>
      _storage.write(_keyName(provider), key);

  @override
  Future<void> deleteKey(LlmProvider provider) =>
      _storage.delete(_keyName(provider));

  @override
  Future<String?> readModel(LlmProvider provider) =>
      _storage.read(_modelName(provider));

  @override
  Future<void> writeModel(LlmProvider provider, String? model) {
    final value = model?.trim() ?? '';
    return value.isEmpty
        ? _storage.delete(_modelName(provider))
        : _storage.write(_modelName(provider), value);
  }

  @override
  Future<LlmProvider?> readActiveProvider() async {
    final name = await _storage.read(_activeProviderName);
    for (final p in LlmProvider.values) {
      if (p.name == name) return p;
    }
    return null;
  }

  @override
  Future<void> writeActiveProvider(LlmProvider provider) =>
      _storage.write(_activeProviderName, provider.name);
}

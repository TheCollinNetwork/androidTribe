import 'dart:convert';

import '../models/platform_connection.dart';
import '../security/redaction.dart';
import '../security/secure_storage.dart';

/// Thrown with a message that is safe to show the user.
class PlatformCredentialException implements Exception {
  final String message;

  const PlatformCredentialException(this.message);

  @override
  String toString() => message;
}

/// Where account credentials (API keys, tokens) for social platforms live.
abstract class PlatformCredentialStore {
  Future<PlatformCredentials?> read(String platform);

  /// Saves every field for [platform]. Throws [PlatformCredentialException]
  /// if a field is missing or blank, and saves nothing in that case.
  Future<void> save(String platform, Map<String, String> values);

  Future<void> remove(String platform);

  /// Key-based platforms that have a complete set of credentials saved.
  Future<Set<String>> connectedPlatforms();
}

/// Keeps each platform's credentials as one record in the app's encrypted
/// storage. Secret values are also registered for redaction, so they are
/// masked if they ever show up in an error message.
class SecurePlatformCredentialStore implements PlatformCredentialStore {
  final SecretStorage _storage;

  SecurePlatformCredentialStore(this._storage);

  String _name(PlatformSpec spec) => 'platform_cred_${spec.slug}';

  @override
  Future<PlatformCredentials?> read(String platform) async {
    final spec = PlatformCatalog.specFor(platform);
    if (spec == null) return null;

    final raw = await _storage.read(_name(spec));
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final stored = (decoded['values'] as Map).cast<String, dynamic>();
      final values = <String, String>{
        for (final f in spec.fields)
          if (stored[f.key] is String) f.key: stored[f.key] as String,
      };
      final credentials = PlatformCredentials(
        values: values,
        savedAt: DateTime.fromMillisecondsSinceEpoch(decoded['savedAt'] as int),
      );
      _registerSecrets(spec, values);
      return credentials;
    } catch (_) {
      return null; // unreadable record -> treated as not connected
    }
  }

  @override
  Future<void> save(String platform, Map<String, String> values) async {
    final spec = PlatformCatalog.specFor(platform);
    if (spec == null) {
      throw PlatformCredentialException("$platform isn't supported yet.");
    }

    final clean = <String, String>{};
    final missing = <String>[];
    for (final field in spec.fields) {
      final value = (values[field.key] ?? '').trim();
      if (value.isEmpty) {
        missing.add(field.label);
      } else {
        clean[field.key] = value;
      }
    }
    if (missing.isNotEmpty) {
      throw PlatformCredentialException('Still needed: ${missing.join(', ')}.');
    }

    await _storage.write(
      _name(spec),
      jsonEncode({
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'values': clean,
      }),
    );
    _registerSecrets(spec, clean);
  }

  @override
  Future<void> remove(String platform) async {
    final spec = PlatformCatalog.specFor(platform);
    if (spec == null) return;
    await _storage.delete(_name(spec));
  }

  @override
  Future<Set<String>> connectedPlatforms() async {
    final connected = <String>{};
    for (final spec in PlatformCatalog.all) {
      if (!spec.usesKeys) continue; // sign-in platforms never connect through keys
      final credentials = await read(spec.platform);
      if (credentials != null && credentials.isCompleteFor(spec)) {
        connected.add(spec.platform);
      }
    }
    return connected;
  }

  void _registerSecrets(PlatformSpec spec, Map<String, String> values) {
    for (final field in spec.fields) {
      final value = values[field.key];
      if (field.secret && value != null) SecretRegistry.register(value);
    }
  }
}

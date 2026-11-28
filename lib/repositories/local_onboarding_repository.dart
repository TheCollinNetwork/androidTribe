import 'dart:convert';

import '../models/onboarding_data.dart';
import '../security/legacy_migration.dart';
import '../security/secure_storage.dart';
import 'onboarding_repository.dart';

/// Saves the user's persona (stage name, writing samples, platforms, AI
/// choice) in encrypted storage on this device. It never leaves the phone.
class LocalOnboardingRepository implements OnboardingRepository {
  final SecretStorage _storage;

  LocalOnboardingRepository(this._storage);

  static const _name = 'data_onboarding_v1';
  static const _legacyName = 'onboarding_data'; // older plain-text location

  @override
  Future<void> save(OnboardingData data) =>
      _storage.write(_name, jsonEncode(data.toJson()));

  @override
  Future<OnboardingData?> load() async {
    final raw = await readWithMigration(
      _storage,
      name: _name,
      legacyName: _legacyName,
    );
    if (raw == null) return null;

    try {
      return OnboardingData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null; // unreadable save -> treated as "not set up yet"
    }
  }

  @override
  Future<void> clear() async {
    await _storage.delete(_name);
    await const LegacyPrefs().remove(_legacyName);
  }
}

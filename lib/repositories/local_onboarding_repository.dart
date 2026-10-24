import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/onboarding_data.dart';
import 'onboarding_repository.dart';

/// Saves onboarding data on-device using SharedPreferences.
///
/// This is a stand-in for a real backend. Data is stored as a JSON string
/// under [_storageKey] in the device's local key-value store, so it
/// persists across app restarts but never leaves the device.
class LocalOnboardingRepository implements OnboardingRepository {
  static const _storageKey = 'onboarding_data';

  @override
  Future<void> save(OnboardingData data) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(data.toJson());
    await prefs.setString(_storageKey, jsonString);
  }

  @override
  Future<OnboardingData?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString == null) return null;

    final map = jsonDecode(jsonString) as Map<String, dynamic>;
    return OnboardingData.fromJson(map);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}

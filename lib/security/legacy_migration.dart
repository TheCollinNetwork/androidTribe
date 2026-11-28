import 'package:shared_preferences/shared_preferences.dart';

import 'secure_storage.dart';

/// Earlier versions kept the persona and schedule in plain local storage.
/// This is the ONLY file allowed to touch that storage: it moves the old
/// data into encrypted storage once, then deletes the plain copy.
class LegacyPrefs {
  const LegacyPrefs();

  Future<String?> read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}

/// Reads [name] from encrypted storage. If it isn't there but an older
/// plain copy is, moves that copy into encrypted storage and deletes it.
Future<String?> readWithMigration(
  SecretStorage storage, {
  required String name,
  required String legacyName,
  LegacyPrefs legacy = const LegacyPrefs(),
}) async {
  final current = await storage.read(name);
  if (current != null) {
    try {
      await legacy.remove(legacyName); // drop any leftover plain copy
    } catch (_) {}
    return current;
  }

  final old = await legacy.read(legacyName);
  if (old == null) return null;

  try {
    await storage.write(name, old);
    await legacy.remove(legacyName);
  } catch (_) {
    // Couldn't move it. Keep the old copy so nothing is lost, and try
    // again next time.
  }
  return old;
}

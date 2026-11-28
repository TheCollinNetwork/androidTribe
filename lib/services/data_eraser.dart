import '../security/legacy_migration.dart';
import '../security/redaction.dart';
import '../security/secure_storage.dart';

/// "Erase all data on this device": API keys, persona, scheduled posts and
/// settings, plus anything older versions left in plain storage.
class DataEraser {
  final SecretStorage _storage;

  const DataEraser(this._storage);

  /// Throws if the data could not be erased, so the screen can say so.
  Future<void> eraseAll() async {
    await _storage.deleteAll();
    await const LegacyPrefs().clearAll();
    SecretRegistry.clear();
  }
}

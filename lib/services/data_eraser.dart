import '../security/legacy_migration.dart';
import '../security/redaction.dart';
import '../security/secure_storage.dart';
import 'reminder_scheduler.dart';

class DataEraser {
  final SecretStorage _storage;
  final ReminderScheduler _reminders;

  const DataEraser(this._storage,
      [this._reminders = const NoReminderScheduler()]);

  /// Throws if the data could not be erased, so the screen can say so.
  Future<void> eraseAll() async {
    try {
      await _reminders.cancelAll();
    } catch (_) {
      // reminders are best effort; the data erase below is what matters
    }
    await _storage.deleteAll();
    await const LegacyPrefs().clearAll();
    SecretRegistry.clear();
  }
}
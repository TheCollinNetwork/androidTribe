import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thrown when the device's secure storage can't keep (or erase) something.
class SecureStorageException implements Exception {
  final String message;

  const SecureStorageException(this.message);

  @override
  String toString() => message;
}

/// The one place private data is kept on the device.
///
/// API keys, the user's persona, scheduled posts and settings all go
/// through this interface. Nothing private is stored anywhere else.
abstract class SecretStorage {
  Future<String?> read(String name);
  Future<void> write(String name, String value);
  Future<void> delete(String name);
  Future<void> deleteAll();
}

/// The thin layer directly over the plugin. It exists so the repair logic
/// in [SecureStorage] can be tested with a fake.
abstract class RawSecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

class _PluginStore implements RawSecureStore {
  final FlutterSecureStorage _plugin = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _plugin.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _plugin.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _plugin.delete(key: key);

  @override
  Future<void> deleteAll() => _plugin.deleteAll();
}

/// Encrypted storage backed by the Android Keystore.
///
/// Two safeguards make it dependable:
///  * Every write is read back and compared, so a save that silently
///    failed is reported instead of looking like it worked.
///  * An unreadable entry (classically: Android restored app data from a
///    backup without the matching Keystore key) is repaired in steps:
///    first just that entry, and only if storage still won't work is
///    everything cleared. Nothing is ever left permanently broken.
class SecureStorage implements SecretStorage {
  final RawSecureStore _raw;

  SecureStorage([RawSecureStore? raw]) : _raw = raw ?? _PluginStore();

  @override
  Future<String?> read(String name) async {
    try {
      return await _raw.read(name);
    } on PlatformException {
      await _bestEffortDelete(name);
      return null;
    }
  }

  @override
  Future<void> write(String name, String value) async {
    try {
      await _raw.write(name, value);
    } on PlatformException {
      await _bestEffortDelete(name);
      try {
        await _raw.write(name, value);
      } on PlatformException {
        await _bestEffortWipe();
        try {
          await _raw.write(name, value);
        } on PlatformException {
          throw const SecureStorageException(
            "This device's secure storage isn't working, so nothing could be saved.",
          );
        }
      }
    }

    final stored = await read(name);
    if (stored != value) {
      throw const SecureStorageException(
        'The device did not keep what was saved. Please try again.',
      );
    }
  }

  @override
  Future<void> delete(String name) async {
    try {
      await _raw.delete(name);
    } on PlatformException {
      await _bestEffortWipe();
    }
  }

  @override
  Future<void> deleteAll() async {
    try {
      await _raw.deleteAll();
    } on PlatformException {
      throw const SecureStorageException(
        'Could not erase the data on this device. Please try again.',
      );
    }
  }

  Future<void> _bestEffortDelete(String name) async {
    try {
      await _raw.delete(name);
    } catch (_) {
      // nothing more we can do for this entry
    }
  }

  Future<void> _bestEffortWipe() async {
    try {
      await _raw.deleteAll();
    } catch (_) {
      // nothing more we can do
    }
  }
}

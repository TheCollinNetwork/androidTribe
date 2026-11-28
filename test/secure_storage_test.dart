import 'package:androidtribe/security/secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A fake of the plugin layer that can be told to misbehave.
class _FakeRaw implements RawSecureStore {
  final Map<String, String> data = {};
  final Set<String> unreadable = {}; // reading these throws
  bool dropWrites = false; // writes "succeed" but nothing is kept
  int writeFailuresLeft = 0; // next N writes throw
  bool failWritesUntilWipe = false; // writes throw until deleteAll runs
  bool failDeleteAll = false;
  int wipes = 0;

  @override
  Future<String?> read(String key) async {
    if (unreadable.contains(key)) throw PlatformException(code: 'decrypt');
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWritesUntilWipe) throw PlatformException(code: 'broken');
    if (writeFailuresLeft > 0) {
      writeFailuresLeft--;
      throw PlatformException(code: 'transient');
    }
    if (!dropWrites) data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    unreadable.remove(key);
    data.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    if (failDeleteAll) throw PlatformException(code: 'nope');
    wipes++;
    failWritesUntilWipe = false;
    unreadable.clear();
    data.clear();
  }
}

Future<Object?> _thrown(Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    return e;
  }
  return null;
}

void main() {
  test('saves and reads back a value', () async {
    final storage = SecureStorage(_FakeRaw());
    await storage.write('a', 'one');
    expect(await storage.read('a'), equals('one'));
  });

  test('reports a save the device silently dropped', () async {
    final raw = _FakeRaw()..dropWrites = true;
    final error = await _thrown(() => SecureStorage(raw).write('a', 'one'));
    expect(error is SecureStorageException, isTrue);
  });

  test('an unreadable entry reads as empty and only that entry is removed', () async {
    final raw = _FakeRaw();
    final storage = SecureStorage(raw);
    await storage.write('good', 'keep me');
    await storage.write('bad', 'lost');
    raw.unreadable.add('bad');

    expect(await storage.read('bad'), isNull);
    expect(await storage.read('good'), equals('keep me'));
    expect(raw.wipes, equals(0));
  });

  test('a one-off write failure is retried without wiping anything', () async {
    final raw = _FakeRaw();
    final storage = SecureStorage(raw);
    await storage.write('other', 'safe');
    raw.writeFailuresLeft = 1;

    await storage.write('a', 'one');
    expect(await storage.read('a'), equals('one'));
    expect(await storage.read('other'), equals('safe'));
    expect(raw.wipes, equals(0));
  });

  test('storage that is broken until reset is repaired by a wipe', () async {
    final raw = _FakeRaw()..failWritesUntilWipe = true;
    final storage = SecureStorage(raw);

    await storage.write('a', 'one');
    expect(await storage.read('a'), equals('one'));
    expect(raw.wipes, equals(1));
  });

  test('gives a clear error when storage can never be written', () async {
    final raw = _FakeRaw()..writeFailuresLeft = 99;
    final error = await _thrown(() => SecureStorage(raw).write('a', 'one'));
    expect(error is SecureStorageException, isTrue);
  });

  test('erasing everything reports failure instead of hiding it', () async {
    final raw = _FakeRaw()..failDeleteAll = true;
    final error = await _thrown(() => SecureStorage(raw).deleteAll());
    expect(error is SecureStorageException, isTrue);
  });
}

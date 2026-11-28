import 'dart:convert';

import 'package:androidtribe/models/platform_connection.dart';
import 'package:androidtribe/security/redaction.dart';
import 'package:androidtribe/security/secure_storage.dart';
import 'package:androidtribe/services/data_eraser.dart';
import 'package:androidtribe/services/platform_credentials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryStorage implements SecretStorage {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String name) async => data[name];

  @override
  Future<void> write(String name, String value) async => data[name] = value;

  @override
  Future<void> delete(String name) async => data.remove(name);

  @override
  Future<void> deleteAll() async => data.clear();
}

Future<Object?> _thrown(Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    return e;
  }
  return null;
}

const _tiktokValues = {
  'client_key': 'TTCLIENTKEY-1234567890',
  'client_secret': 'TTCLIENTSECRET-1234567890',
  'access_token': 'TTACCESSTOKEN-1234567890',
  'refresh_token': 'TTREFRESHTOKEN-1234567890',
};

const _instagramValues = {
  'access_token': 'IGTOKEN-abcdefghijklmnop',
  'account_id': '17841405822304914',
};

void main() {
  test('every platform the app offers has a spec with a guide and an https link', () {
    const expected = ['Instagram', 'TikTok', 'X / Twitter', 'YouTube', 'Facebook', 'Threads'];
    for (final name in expected) {
      final spec = PlatformCatalog.specFor(name);
      expect(spec, isNotNull, reason: name);
      expect(spec!.fields.isNotEmpty, isTrue, reason: name);
      expect(spec.steps.length >= 3, isTrue, reason: '$name needs a real guide');
      expect(spec.portalUrl.startsWith('https://'), isTrue, reason: name);
    }
  });

  test('every guide has titled steps and ends by telling you to paste', () {
    for (final spec in PlatformCatalog.all) {
      for (final step in spec.steps) {
        expect(step.title.trim().isNotEmpty, isTrue, reason: '${spec.platform} step title');
        expect(step.body.trim().isNotEmpty, isTrue, reason: '${spec.platform}: ${step.title}');
      }
      expect(spec.steps.last.title.startsWith('Paste'), isTrue,
          reason: '${spec.platform} guide should end with the paste step');
    }
  });

  test('key-based platforms ask for at least one value; the catalog uses both methods', () {
    final keyBased = PlatformCatalog.all.where((s) => s.usesKeys).toList();
    for (final spec in keyBased) {
      expect(spec.fields.isNotEmpty, isTrue, reason: spec.platform);
    }
    expect(keyBased.isNotEmpty, isTrue);
    expect(PlatformCatalog.all.any((s) => !s.usesKeys), isTrue);
  });

  test('a sign-in platform is never counted as connected through stray keys', () async {
    final storage = _MemoryStorage();
    final store = SecurePlatformCredentialStore(storage);
    final signIn = PlatformCatalog.all.where((s) => !s.usesKeys).toList();

    for (final spec in signIn) {
      storage.data['platform_cred_${spec.slug}'] = jsonEncode({
        'savedAt': DateTime(2030).millisecondsSinceEpoch,
        'values': {for (final f in spec.fields) f.key: 'value-for-${f.key}-12345'},
      });
    }

    final connected = await store.connectedPlatforms();
    for (final spec in signIn) {
      expect(connected.contains(spec.platform), isFalse, reason: spec.platform);
    }
    SecretRegistry.clear();
  });

  test('anything that looks like a secret is marked secret', () {
    for (final spec in PlatformCatalog.all) {
      final keys = spec.fields.map((f) => f.key).toList();
      expect(keys.toSet().length == keys.length, isTrue, reason: '${spec.platform} has duplicate field keys');
      for (final field in spec.fields) {
        final k = field.key;
        final looksSecret = k.contains('secret') || k.contains('token') || k == 'api_key';
        if (looksSecret) {
          expect(field.secret, isTrue, reason: '${spec.platform}.$k must be secret');
        }
      }
    }
  });

  test('keys are saved encrypted, read back, and never touch plain storage', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = _MemoryStorage();
    final store = SecurePlatformCredentialStore(storage);

    await store.save('TikTok', Map.of(_tiktokValues));

    expect(storage.data.keys.any((k) => k.startsWith('platform_cred_')), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('platform_cred_tiktok'), isNull);

    final read = await store.read('TikTok');
    expect(read!.values['client_secret'], equals(_tiktokValues['client_secret']));
    SecretRegistry.clear();
  });

  test('a missing or blank value saves nothing and says what is needed', () async {
    final storage = _MemoryStorage();
    final store = SecurePlatformCredentialStore(storage);

    final error = await _thrown(
      () => store.save('TikTok', {..._tiktokValues, 'refresh_token': '   '}),
    );

    expect(error is PlatformCredentialException, isTrue);
    expect(error.toString(), contains('Refresh token'));
    expect(storage.data.isEmpty, isTrue);
  });

  test('values are trimmed and unknown fields are dropped', () async {
    final storage = _MemoryStorage();
    final store = SecurePlatformCredentialStore(storage);

    await store.save('Instagram', {
      'access_token': '  IGTOKEN-abcdefghijklmnop  ',
      'account_id': '17841405822304914',
      'sneaky_extra': 'should not be kept',
    });

    final read = await store.read('Instagram');
    expect(read!.values['access_token'], equals('IGTOKEN-abcdefghijklmnop'));
    expect(read.values.containsKey('sneaky_extra'), isFalse);
    SecretRegistry.clear();
  });

  test('saved secrets are masked in text, but plain IDs are left alone', () async {
    SecretRegistry.clear();
    final store = SecurePlatformCredentialStore(_MemoryStorage());
    await store.save('Instagram', Map.of(_instagramValues));

    final masked = redactSecrets('failed with IGTOKEN-abcdefghijklmnop for 17841405822304914');
    expect(masked, isNot(contains('IGTOKEN-abcdefghijklmnop')));
    expect(masked, contains('17841405822304914'));
    SecretRegistry.clear();
  });

  test('only the last four characters of a long secret are ever shown', () {
    final creds = PlatformCredentials(
      values: {'access_token': 'IGTOKEN-abcdefghijklmnop', 'short': 'abc12345'},
      savedAt: DateTime(2030),
    );
    expect(creds.maskedTail('access_token'), equals('mnop'));
    expect(creds.maskedTail('short'), equals('')); // too short to reveal anything
    expect(creds.maskedTail('missing'), equals(''));
  });

  test('an unreadable record or unknown platform reads as not connected', () async {
    final storage = _MemoryStorage();
    final store = SecurePlatformCredentialStore(storage);
    storage.data['platform_cred_instagram'] = 'not json at all';

    expect(await store.read('Instagram'), isNull);
    expect(await store.read('MySpace'), isNull);
  });

  test('connected platforms reflect what is saved, and removing works', () async {
    final storage = _MemoryStorage();
    final store = SecurePlatformCredentialStore(storage);
    expect((await store.connectedPlatforms()).isEmpty, isTrue);

    await store.save('Instagram', Map.of(_instagramValues));
    await store.save('TikTok', Map.of(_tiktokValues));
    expect(await store.connectedPlatforms(), equals({'Instagram', 'TikTok'}));

    await store.remove('Instagram');
    expect(await store.connectedPlatforms(), equals({'TikTok'}));
    SecretRegistry.clear();
  });

  test('a record missing a field does not count as connected', () async {
    final storage = _MemoryStorage();
    final store = SecurePlatformCredentialStore(storage);
    storage.data['platform_cred_instagram'] = jsonEncode({
      'savedAt': DateTime(2030).millisecondsSinceEpoch,
      'values': {'access_token': 'IGTOKEN-abcdefghijklmnop'},
    });

    expect((await store.connectedPlatforms()).isEmpty, isTrue);
    SecretRegistry.clear();
  });

  test('erasing all data removes every saved platform key', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = _MemoryStorage();
    final store = SecurePlatformCredentialStore(storage);
    await store.save('Instagram', Map.of(_instagramValues));
    await store.save('TikTok', Map.of(_tiktokValues));

    await DataEraser(storage).eraseAll();

    expect(storage.data.isEmpty, isTrue);
    expect((await store.connectedPlatforms()).isEmpty, isTrue);
  });
}

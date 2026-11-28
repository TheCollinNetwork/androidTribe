import 'dart:async';
import 'dart:convert';

import 'package:androidtribe/models/dashboard_models.dart';
import 'package:androidtribe/models/onboarding_data.dart';
import 'package:androidtribe/repositories/local_onboarding_repository.dart';
import 'package:androidtribe/security/redaction.dart';
import 'package:androidtribe/security/secure_storage.dart';
import 'package:androidtribe/services/data_eraser.dart';
import 'package:androidtribe/services/schedule_controller.dart';
import 'package:androidtribe/services/schedule_repository.dart';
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

class _MemoryScheduleRepo implements ScheduleRepository {
  List<ScheduledPost> saved = [];
  bool failNextSave = false;
  Future<void>? gate; // lets a test hold a save open

  @override
  Future<List<ScheduledPost>> loadAll() async => List.of(saved);

  @override
  Future<void> saveAll(List<ScheduledPost> posts) async {
    if (gate != null) await gate;
    if (failNextSave) {
      failNextSave = false;
      throw Exception('disk full');
    }
    saved = List.of(posts);
  }
}

OnboardingData _persona() => OnboardingData(
      stageName: 'Nova',
      writingStyleReferences: 'late nights and second chances',
      selectedPlatforms: {'Instagram', 'TikTok'},
      selectedLlm: 'Claude',
    );

ScheduledPost _post(String id, DateTime time, {String platform = 'Instagram'}) =>
    ScheduledPost(id: id, platform: platform, caption: 'caption $id', time: time);

Future<Object?> _thrown(Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    return e;
  }
  return null;
}

void main() {
  test('the persona is saved in encrypted storage, not plain storage', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = _MemoryStorage();
    await LocalOnboardingRepository(storage).save(_persona());

    expect(storage.data.isNotEmpty, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('onboarding_data'), isNull);

    final loaded = await LocalOnboardingRepository(storage).load();
    expect(loaded!.stageName, equals('Nova'));
  });

  test('an older plain-text persona is moved into encrypted storage and deleted', () async {
    SharedPreferences.setMockInitialValues({
      'onboarding_data': jsonEncode(_persona().toJson()),
    });
    final storage = _MemoryStorage();

    final loaded = await LocalOnboardingRepository(storage).load();
    expect(loaded!.stageName, equals('Nova'));
    expect(storage.data.containsKey('data_onboarding_v1'), isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('onboarding_data'), isNull);
  });

  test('an older plain-text schedule is migrated too', () async {
    final time = DateTime(2030, 1, 2, 18);
    SharedPreferences.setMockInitialValues({
      'scheduled_posts_v1': jsonEncode([_post('a', time).toJson()]),
    });
    final storage = _MemoryStorage();

    final posts = await LocalScheduleRepository(storage).loadAll();
    expect(posts.length == 1 && posts.first.id == 'a', isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('scheduled_posts_v1'), isNull);
    expect(storage.data.containsKey('data_schedule_v1'), isTrue);
  });

  test('scheduled posts survive a restart and stay in time order', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = _MemoryStorage();
    final first = ScheduleController(LocalScheduleRepository(storage));
    await first.add([
      _post('late', DateTime(2030, 1, 2, 20)),
      _post('early', DateTime(2030, 1, 2, 9), platform: 'TikTok'),
    ]);

    final second = ScheduleController(LocalScheduleRepository(storage));
    await second.load();
    expect(second.posts.map((p) => p.id).toList(), equals(['early', 'late']));
  });

  test('editing and deleting are saved', () async {
    final repo = _MemoryScheduleRepo();
    final controller = ScheduleController(repo);
    await controller.add([_post('a', DateTime(2030, 1, 2, 9))]);

    await controller.update(
      controller.posts.first.copyWith(caption: 'changed'),
    );
    expect(repo.saved.first.caption, equals('changed'));

    await controller.remove('a');
    expect(repo.saved.isEmpty, isTrue);
  });

  test('a failed save is undone and reported, not silently kept', () async {
    final repo = _MemoryScheduleRepo();
    final controller = ScheduleController(repo);
    await controller.add([_post('a', DateTime(2030, 1, 2, 9))]);

    repo.failNextSave = true;
    final error = await _thrown(
      () => controller.add([_post('b', DateTime(2030, 1, 3, 9))]),
    );

    expect(error, isNotNull);
    expect(controller.posts.map((p) => p.id).toList(), equals(['a']));
  });

  test('a save that finishes after the controller is gone does not crash', () async {
    final repo = _MemoryScheduleRepo();
    final controller = ScheduleController(repo);
    await controller.load();

    final gate = Completer<void>();
    repo.gate = gate.future;
    final pending = controller.add([_post('a', DateTime(2030, 1, 2, 9))]);
    controller.dispose();
    gate.complete();

    expect(await _thrown(() => pending), isNull);
  });

  test('erasing everything clears secrets, data and the redaction registry', () async {
    SharedPreferences.setMockInitialValues({'onboarding_data': 'old plain copy'});
    final storage = _MemoryStorage();
    await storage.write('llm_key_claude', 'sk-ant-secret-secret');
    await LocalOnboardingRepository(storage).save(_persona());
    SecretRegistry.register('registered-secret-value');

    await DataEraser(storage).eraseAll();

    expect(storage.data.isEmpty, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('onboarding_data'), isNull);
    expect(redactSecrets('registered-secret-value'), equals('registered-secret-value'));
  });
}

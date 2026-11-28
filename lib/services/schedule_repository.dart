import 'dart:convert';

import '../models/dashboard_models.dart';
import '../security/legacy_migration.dart';
import '../security/secure_storage.dart';

/// Where scheduled posts are saved. The screens only know this interface,
/// so a real backend could replace the local version later.
abstract class ScheduleRepository {
  Future<List<ScheduledPost>> loadAll();
  Future<void> saveAll(List<ScheduledPost> posts);
}

/// Keeps scheduled posts (captions included) in encrypted storage on this
/// device.
class LocalScheduleRepository implements ScheduleRepository {
  final SecretStorage _storage;

  LocalScheduleRepository(this._storage);

  static const _name = 'data_schedule_v1';
  static const _legacyName = 'scheduled_posts_v1'; // older plain-text location

  @override
  Future<List<ScheduledPost>> loadAll() async {
    final raw = await readWithMigration(
      _storage,
      name: _name,
      legacyName: _legacyName,
    );
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    final posts = <ScheduledPost>[];
    for (final entry in decoded) {
      try {
        posts.add(ScheduledPost.fromJson(entry as Map<String, dynamic>));
      } catch (_) {
        // Skip an entry that can't be read rather than losing the rest.
      }
    }
    return posts;
  }

  @override
  Future<void> saveAll(List<ScheduledPost> posts) => _storage.write(
        _name,
        jsonEncode(posts.map((p) => p.toJson()).toList()),
      );
}

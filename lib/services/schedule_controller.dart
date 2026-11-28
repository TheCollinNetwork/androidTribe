import 'package:flutter/foundation.dart';

import '../models/dashboard_models.dart';
import '../utils/date_format.dart';
import 'schedule_repository.dart';

/// Holds every scheduled post and saves each change to the device.
///
/// Screens listen to this (with ListenableBuilder), so scheduling in Create
/// shows up in Calendar and on the Dashboard right away.
class ScheduleController extends ChangeNotifier {
  final ScheduleRepository _repository;

  List<ScheduledPost> _posts = [];
  Future<void>? _loading;
  bool _disposed = false;

  ScheduleController(this._repository);

  /// All scheduled posts, soonest first.
  List<ScheduledPost> get posts => List.unmodifiable(_posts);

  /// Posts on a given calendar day, in time order.
  List<ScheduledPost> postsOn(DateTime day) =>
      _posts.where((p) => isSameDay(p.time, day)).toList();

  /// Reads saved posts from the device. Safe to call more than once.
  Future<void> load() => _loading ??= _loadFromRepository();

  Future<void> _loadFromRepository() async {
    try {
      _posts = _sorted(await _repository.loadAll());
    } catch (_) {
      _posts = [];
    }
    _notify();
  }

  Future<void> add(List<ScheduledPost> newPosts) =>
      _change((list) => list.addAll(newPosts));

  Future<void> update(ScheduledPost post) => _change((list) {
        final index = list.indexWhere((p) => p.id == post.id);
        if (index >= 0) list[index] = post;
      });

  Future<void> remove(String id) =>
      _change((list) => list.removeWhere((p) => p.id == id));

  /// Applies a change, shows it immediately, then saves. If saving fails
  /// the change is undone and the error is passed on so the screen can
  /// tell the user.
  Future<void> _change(void Function(List<ScheduledPost> list) edit) async {
    await load(); // never overwrite saved posts we haven't read yet

    final before = _posts;
    final next = List<ScheduledPost>.of(_posts);
    edit(next);
    _posts = _sorted(next);
    _notify();

    try {
      await _repository.saveAll(_posts);
    } catch (_) {
      _posts = before;
      _notify();
      rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// A save can finish after the screen is gone; don't notify then.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  List<ScheduledPost> _sorted(List<ScheduledPost> list) {
    final copy = List<ScheduledPost>.of(list);
    copy.sort((a, b) => a.time.compareTo(b.time));
    return copy;
  }
}

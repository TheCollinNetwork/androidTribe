import 'package:flutter/foundation.dart';

import '../models/dashboard_models.dart';
import '../security/safe_log.dart';
import '../utils/date_format.dart';
import 'reminder_scheduler.dart';
import 'schedule_repository.dart';

/// Holds every scheduled post, saves each change to the device, and keeps
/// the phone's reminders in step with what is saved.
///
/// Screens listen to this (with ListenableBuilder), so scheduling in Create
/// shows up in Calendar and on the Dashboard right away.
class ScheduleController extends ChangeNotifier {
  final ScheduleRepository _repository;
  final ReminderScheduler _reminders;

  List<ScheduledPost> _posts = [];
  Future<void>? _loading;
  bool _disposed = false;

  ScheduleController(this._repository, [ReminderScheduler? reminders])
      : _reminders = reminders ?? const NoReminderScheduler();

  /// All scheduled posts, soonest first.
  List<ScheduledPost> get posts => List.unmodifiable(_posts);

  /// Posts on a given calendar day, in time order.
  List<ScheduledPost> postsOn(DateTime day) =>
      _posts.where((p) => isSameDay(p.time, day)).toList();

  /// Whether the phone will actually show reminders right now.
  Future<bool> remindersOn() async {
    try {
      return await _reminders.isAllowed();
    } catch (_) {
      return false;
    }
  }

  /// Reads saved posts from the device. Safe to call more than once.
  Future<void> load() => _loading ??= _loadFromRepository();

  Future<void> _loadFromRepository() async {
    try {
      _posts = _sorted(await _repository.loadAll());
    } catch (_) {
      _posts = [];
    }
    _notify();
    await _syncReminders();
  }

  Future<void> add(List<ScheduledPost> newPosts) async {
    // Asked here so the permission prompt appears the first time someone
    // schedules, in context. A "no" never blocks saving.
    try {
      await _reminders.requestPermission();
    } catch (e) {
      SafeLog.e('Could not ask for notification permission', e);
    }
    await _change((list) => list.addAll(newPosts));
  }

  Future<void> update(ScheduledPost post) => _change((list) {
        final index = list.indexWhere((p) => p.id == post.id);
        if (index >= 0) list[index] = post;
      });

  Future<void> remove(String id) =>
      _change((list) => list.removeWhere((p) => p.id == id));

  /// Applies a change, shows it immediately, then saves. If saving fails
  /// the change is undone and the error is passed on so the screen can
  /// tell the user. Reminders are only touched after a successful save.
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
    await _syncReminders();
  }

  /// A reminder problem must never undo or fail a save.
  Future<void> _syncReminders() async {
    try {
      await _reminders.sync(_posts);
    } catch (e) {
      SafeLog.e('Could not update reminders', e);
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
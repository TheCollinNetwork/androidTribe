import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/dashboard_models.dart';
import '../theme/platform_colors.dart';

/// Turns scheduled posts into phone notifications. Nothing here posts
/// anything: it only reminds the user at the time they chose.
abstract class ReminderScheduler {
  /// Asks the OS for permission to show notifications. Returns whether
  /// notifications are allowed afterwards.
  Future<bool> requestPermission();

  Future<bool> isAllowed();

  /// Makes the pending reminders match [posts] exactly.
  Future<void> sync(List<ScheduledPost> posts);

  Future<void> cancelAll();
}

/// Used in tests and anywhere reminders are not wanted.
class NoReminderScheduler implements ReminderScheduler {
  const NoReminderScheduler();

  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<bool> isAllowed() async => false;
  @override
  Future<void> sync(List<ScheduledPost> posts) async {}
  @override
  Future<void> cancelAll() async {}
}

/// Local notifications via flutter_local_notifications.
///
/// Privacy: the notification never contains the caption, only the
/// platform name, because notifications can show on a locked screen and
/// the plugin keeps pending ones in the app's own (unencrypted) native
/// storage so they survive a reboot.
class LocalReminderScheduler implements ReminderScheduler {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _init;

  /// iOS allows 64 pending notifications; stay under it everywhere.
  static const int _maxPending = 60;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'post_reminders',
      'Post reminders',
      channelDescription: 'Reminders for posts you scheduled',
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.private,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _ensureInit() => _init ??= _doInit();

  Future<void> _doInit() async {
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> requestPermission() async {
    await _ensureInit();
    final android = _android;
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _ios;
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<bool> isAllowed() async {
    await _ensureInit();
    final android = _android;
    if (android != null) return await android.areNotificationsEnabled() ?? false;
    final ios = _ios;
    if (ios != null) return (await ios.checkPermissions())?.isEnabled ?? false;
    return false;
  }

  @override
  Future<void> sync(List<ScheduledPost> posts) async {
    await _ensureInit();
    await _plugin.cancelAll();

    final now = DateTime.now();
    final upcoming = posts.where((p) => p.time.isAfter(now)).take(_maxPending);
    for (final p in upcoming) {
      await _plugin.zonedSchedule(
        _idFor(p.id),
        'Time to post',
        'Your ${platformLabel(p.platform)} post is ready. Open TribeBuilder to copy or share it.',
        // Only the instant matters for a one-time notification.
        tz.TZDateTime.from(p.time, tz.UTC),
        _details,
        // Inexact avoids the exact-alarm permission. It can arrive a few
        // minutes late when the phone is dozing.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    await _ensureInit();
    await _plugin.cancelAll();
  }

  /// Stable 31-bit id for a post id (FNV-1a).
  static int _idFor(String id) {
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }
}
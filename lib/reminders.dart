import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_10y.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';

typedef ReminderState = ({
  bool? allowed,
  DateTime? scheduledUntil,
  bool failed,
});

abstract interface class ReminderService {
  Future<bool> request();
  Future<ReminderState> reconcile(ReminderSettings settings, int todayTotal);
}

const _tag = 'hydration/';
const _channel = AndroidNotificationDetails(
  'hydration',
  '喝水提醒',
  channelDescription: '按你设置的时段提醒喝水',
);

/// Calendrical arithmetic keeps wall times stable when a DST change falls in the window.
List<tz.TZDateTime> reminderDates(
  tz.TZDateTime now,
  ReminderSettings settings,
  int todayTotal,
) {
  if (!settings.enabled) return [];
  final slots = settings.minutes;
  if (slots.isEmpty) return [];
  final result = <tz.TZDateTime>[];
  for (var offset = 0; result.length < 56; offset++) {
    if (offset == 0 && todayTotal >= settings.goal) continue;
    final day = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + offset,
    );
    for (final minute in slots) {
      final date = tz.TZDateTime(
        now.location,
        day.year,
        day.month,
        day.day,
        minute ~/ 60,
        minute % 60,
      );
      if (date.isAfter(now) && !result.contains(date)) result.add(date);
      if (result.length == 56) break;
    }
  }
  return result;
}

class SystemReminders implements ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool get _mobile =>
      !kIsWeb &&
      [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ].contains(defaultTargetPlatform);
  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<void> _initialize() async {
    if (_ready) return;
    zones.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_water_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> request() async {
    if (!_mobile) return false;
    await _initialize();
    final android = _android;
    if (android != null)
      return await android.requestNotificationsPermission() ?? false;
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<ReminderState> reconcile(
    ReminderSettings settings,
    int todayTotal,
  ) async {
    if (!_mobile) return (allowed: null, scheduledUntil: null, failed: false);
    try {
      await _initialize();
      final allowed =
          await _android?.areNotificationsEnabled() ??
          (await _ios?.checkPermissions())?.isEnabled ??
          false;
      final location = tz.getLocation(
        (await FlutterTimezone.getLocalTimezone()).identifier,
      );
      final now = tz.TZDateTime.now(location);
      final dates = allowed
          ? reminderDates(now, settings, todayTotal)
          : <tz.TZDateTime>[];
      final wanted = {
        for (final date in dates) date.millisecondsSinceEpoch ~/ 60000: date,
      };
      final pending = await _plugin.pendingNotificationRequests();
      final kept = <int>{};
      for (final request in pending) {
        if (!(request.payload?.startsWith(_tag) ?? false)) continue;
        final date = wanted[request.id];
        if (date != null &&
            request.payload == '$_tag${date.millisecondsSinceEpoch}') {
          kept.add(request.id);
        } else {
          await _plugin.cancel(id: request.id);
        }
      }
      for (final entry in wanted.entries) {
        if (kept.contains(entry.key)) continue;
        if (!entry.value.isAfter(tz.TZDateTime.now(location))) continue;
        await _plugin.zonedSchedule(
          id: entry.key,
          title: '喝水时间',
          body: '喝杯水，休息一下。',
          scheduledDate: entry.value,
          notificationDetails: const NotificationDetails(
            android: _channel,
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '$_tag${entry.value.millisecondsSinceEpoch}',
        );
      }
      return (
        allowed: allowed,
        scheduledUntil: dates.lastOrNull,
        failed: false,
      );
    } catch (_) {
      return (allowed: null, scheduledUntil: null, failed: true);
    }
  }
}

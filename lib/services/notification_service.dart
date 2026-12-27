import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../data/app_database.dart';
import '../data/settings_store.dart';
import '../models/medicine.dart';
import '../models/enums.dart';
import '../utils/date_time_utils.dart';

const String kActionTake = 'TAKE_DOSE';
const String kActionSkip = 'SKIP_DOSE';
const String kActionSnooze = 'SNOOZE_DOSE';

// v2 channel: created with alarm audio attributes so reminders ring like an alarm.
const String kChannelId = 'mediremind_alarms_v2';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Set when a reminder should open the in-app alarm screen (tap / full-screen intent).
  final ValueNotifier<Map<String, dynamic>?> pendingAlarm = ValueNotifier(null);

  Future<void> init({Future<void> Function(String? payload)? onTap}) async {
    if (_ready) return;
    WidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    try {
      final dynamic tzName = await FlutterTimezone.getLocalTimezone();
      final name = tzName is String ? tzName : tzName.toString();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      try { tz.setLocalLocation(tz.getLocation('Asia/Karachi')); } catch (_) { tz.setLocalLocation(tz.UTC); }
    }

    const androidInit = AndroidInitializationSettings('@drawable/ic_stat_mediremind');
    const initSettings = InitializationSettings(android: androidInit);
    await plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (resp) async {
        final action = resp.actionId;
        if (action == null || action.isEmpty) {
          // Plain tap / full-screen intent -> open the alarm screen
          final p = decodePayload(resp.payload);
          if (p != null) pendingAlarm.value = p;
        } else {
          await _handleResponse(resp);
        }
        if (onTap != null) await onTap(resp.payload);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
    _ready = true;
  }

  /// Payload that launched the app (from a full-screen alarm), if any.
  Future<Map<String, dynamic>?> getLaunchPayload() async {
    try {
      final details = await plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      return decodePayload(details.notificationResponse?.payload);
    } catch (_) {
      return null;
    }
  }

  NotificationDetails _details({required bool sound, required bool vibrate, required bool fullScreen}) {
    // Channel settings (sound/vibration) are immutable on Android 8+, so use a
    // channel variant per settings combination.
    final String channelId;
    final String channelName;
    if (sound && vibrate) {
      channelId = kChannelId;
      channelName = 'Medicine alarms';
    } else if (sound) {
      channelId = '${kChannelId}_sound';
      channelName = 'Medicine alarms (sound)';
    } else if (vibrate) {
      channelId = '${kChannelId}_vibrate';
      channelName = 'Medicine alarms (vibrate only)';
    } else {
      channelId = '${kChannelId}_silent';
      channelName = 'Medicine alarms (silent)';
    }

    final android = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'Alarm-style medicine reminders',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      // Route the sound through the ALARM stream (loud even in silent mode) and keep ringing.
      playSound: sound,
      sound: sound ? const RawResourceAndroidNotificationSound('alarm_tone') : null,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      additionalFlags: sound ? Int32List.fromList(const [4]) : null,
      enableVibration: vibrate,
      vibrationPattern: vibrate ? Int64List.fromList(const [0, 800, 500, 800, 500, 800]) : null,
      fullScreenIntent: fullScreen,
      ongoing: true,
      autoCancel: false,
      ticker: 'Medicine alarm',
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(kActionTake, 'Taken', showsUserInterface: true, cancelNotification: true),
        AndroidNotificationAction(kActionSnooze, 'Snooze', showsUserInterface: true, cancelNotification: true),
        AndroidNotificationAction(kActionSkip, 'Skip', showsUserInterface: true, cancelNotification: true),
      ],
    );
    return NotificationDetails(android: android);
  }

  int _notifId(int medicineId, String dateKey, int minutes) {
    final raw = '$medicineId|$dateKey|$minutes'.hashCode & 0x7fffffff;
    return raw == 0 ? 1 : raw;
  }

  String encodePayload({required int medicineId, required String dateKey, required int minutes, bool isSnooze = false}) =>
      jsonEncode({'medicineId': medicineId, 'date': dateKey, 'minutes': minutes, 'snooze': isSnooze});

  Map<String, dynamic>? decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try { return jsonDecode(payload) as Map<String, dynamic>; } catch (_) { return null; }
  }

  Future<void> scheduleForMedicine(Medicine med, {int daysAhead = 10}) async {
    if (med.id == null) return;
    final settings = SettingsStore();
    final enabled = await settings.notificationsEnabled();
    if (!enabled || !med.isActive) return;
    final sound = await settings.soundEnabled();
    final vibrate = await settings.vibrationEnabled();
    final fullScreen = await settings.fullScreenEnabled();

    final start = DT.parseKey(med.startDate);
    final end = med.endDate != null ? DT.parseKey(med.endDate!) : null;
    final now = DateTime.now();
    final from = DT.dateOnly(now);
    for (int i = 0; i < daysAhead; i++) {
      final day = from.add(Duration(days: i));
      if (day.isBefore(DT.dateOnly(start))) continue;
      if (end != null && day.isAfter(DT.dateOnly(end))) continue;
      final dateKey = DT.todayKey(day);
      for (final t in med.reminderTimes) {
        final scheduled = DateTime(day.year, day.month, day.day, t.hour, t.minute);
        if (scheduled.isBefore(now)) continue;
        final id = _notifId(med.id!, dateKey, t.minutesOfDay);
        final payload = encodePayload(medicineId: med.id!, dateKey: dateKey, minutes: t.minutesOfDay);
        final title = 'Time for ${med.name}';
        final body = '${med.dosage.isEmpty ? med.type.label : med.dosage} • ${DT.fmtMinutes(t.minutesOfDay)}';
        await plugin.zonedSchedule(
          id,
          title,
          body,
          tz.TZDateTime.from(scheduled, tz.local),
          _details(sound: sound, vibrate: vibrate, fullScreen: fullScreen),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          payload: payload,
          matchDateTimeComponents: null,
        );
      }
    }
  }

  Future<void> cancelForMedicine(Medicine med) async {
    if (med.id == null) return;
    final now = DT.dateOnly(DateTime.now());
    for (int i = -2; i < 13; i++) {
      final day = now.add(Duration(days: i));
      final key = DT.todayKey(day);
      for (final t in med.reminderTimes) {
        await plugin.cancel(_notifId(med.id!, key, t.minutesOfDay));
      }
    }
  }

  Future<void> rescheduleForMedicine(Medicine med) async {
    await cancelForMedicine(med);
    if (med.isActive) await scheduleForMedicine(med);
  }

  Future<void> scheduleSnooze({required Medicine med, required String dateKey, required int minutes}) async {
    final settings = SettingsStore();
    final snoozeMin = await settings.snoozeMinutes();
    final sound = await settings.soundEnabled();
    final vibrate = await settings.vibrationEnabled();
    final fullScreen = await settings.fullScreenEnabled();
    final when = DateTime.now().add(Duration(minutes: snoozeMin));
    final id = (_notifId(med.id!, dateKey, minutes) + 99991) & 0x7fffffff;
    final payload = encodePayload(medicineId: med.id!, dateKey: dateKey, minutes: minutes, isSnooze: true);
    await plugin.zonedSchedule(
      id,
      'Snoozed: ${med.name}',
      '${med.dosage.isEmpty ? med.type.label : med.dosage} • tap to open',
      tz.TZDateTime.from(when, tz.local),
      _details(sound: sound, vibrate: vibrate, fullScreen: fullScreen),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  Future<void> cancelSnooze(int medicineId, String dateKey, int minutes) async {
    final id = (_notifId(medicineId, dateKey, minutes) + 99991) & 0x7fffffff;
    await plugin.cancel(id);
  }

  /// Stops ringing/clears both the reminder and its snoozed copy for a dose.
  Future<void> cancelDose(int medicineId, String dateKey, int minutes) async {
    await plugin.cancel(_notifId(medicineId, dateKey, minutes));
    await plugin.cancel((_notifId(medicineId, dateKey, minutes) + 99991) & 0x7fffffff);
  }

  Future<void> cancelAll() async => plugin.cancelAll();
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try { tzdata.initializeTimeZones(); tz.setLocalLocation(tz.getLocation('Asia/Karachi')); } catch (_) { try { tz.setLocalLocation(tz.UTC); } catch (_) {} }
  await _handleResponse(response);
}

Future<void> _handleResponse(NotificationResponse response) async {
  final payloadStr = response.payload;
  if (payloadStr == null || payloadStr.isEmpty) return;
  Map<String, dynamic> data;
  try { data = jsonDecode(payloadStr) as Map<String, dynamic>; } catch (_) { return; }
  final action = response.actionId;
  if (action == null || action.isEmpty) return;

  final medId = data['medicineId'] as int?;
  final dateKey = data['date'] as String?;
  final minutes = data['minutes'] as int?;
  if (medId == null || dateKey == null || minutes == null) return;

  final db = AppDatabase.instance;
  final med = await db.getMedicine(medId);
  final medName = med?.name ?? 'Medicine';
  final dosage = med?.dosage ?? '';
  final type = med?.type.name ?? 'other';

  if (action == kActionTake) {
    await db.upsertDoseStatus(medicineId: medId, medicineName: medName, medicineDosage: dosage, medicineType: type,
      scheduledDate: dateKey, scheduledMinutes: minutes, status: 'taken', actualTakenTime: DateTime.now().toIso8601String());
    await NotificationService.instance.cancelDose(medId, dateKey, minutes);
  } else if (action == kActionSkip) {
    await db.upsertDoseStatus(medicineId: medId, medicineName: medName, medicineDosage: dosage, medicineType: type,
      scheduledDate: dateKey, scheduledMinutes: minutes, status: 'skipped', actualTakenTime: null);
    await NotificationService.instance.cancelDose(medId, dateKey, minutes);
  } else if (action == kActionSnooze) {
    if (med != null) {
      await NotificationService.instance.init();
      await NotificationService.instance.scheduleSnooze(med: med, dateKey: dateKey, minutes: minutes);
    }
  }
}

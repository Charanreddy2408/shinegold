import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/l10n/app_text.dart';
import '../../data/models/harvest_reminder.dart';

/// Local notifications for harvest reminders (5 days before harvest by default).
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  static const _channelId = 'harvest_reminders';
  static const _notificationHour = 9;

  Future<void> initialize() async {
    if (_initialized) return;

    // Local scheduled notifications are not supported on Flutter web.
    if (kIsWeb) {
      _initialized = true;
      return;
    }

    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    } catch (_) {
      // Keep default UTC if location data missing.
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      AndroidNotificationChannel(
        _channelId,
        AppText.now.syncHarvestReminders,
        importance: Importance.high,
      ),
    );

    _initialized = true;
  }

  /// Requests notification permission at app start (Android 13+ / iOS).
  Future<bool> requestPermissionAtStartup() async {
    await initialize();
    if (kIsWeb) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      var granted = (await Permission.notification.status).isGranted;
      if (!granted) {
        granted = (await Permission.notification.request()).isGranted;
        await androidPlugin?.requestNotificationsPermission();
      }
      // Do not open the system "Alarms & reminders" settings on every launch —
      // that hijacks the UI. Exact alarms are requested only when scheduling.
      return granted;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
      return granted;
    }

    return true;
  }

  Future<void> syncHarvestReminders(List<HarvestReminder> reminders) async {
    await initialize();
    if (kIsWeb) return;

    await _plugin.cancelAll();

    final now = tz.TZDateTime.now(tz.local);

    for (final reminder in reminders) {
      if (reminder.farmId.isEmpty) continue;

      var when = tz.TZDateTime(
        tz.local,
        reminder.remindOn.year,
        reminder.remindOn.month,
        reminder.remindOn.day,
        _notificationHour,
      );

      // If remind day already passed but harvest is still upcoming, notify soon.
      if (when.isBefore(now) && reminder.daysUntilHarvest >= 0) {
        when = now.add(const Duration(minutes: 1));
      }
      if (when.isBefore(now)) continue;

      final id = reminder.farmId.hashCode & 0x7fffffff;
      final text = AppText.now;
      final harvest = reminder.harvestDate;
      // Counted from the day it is shown, not the day it is set.
      final days = DateTime.utc(harvest.year, harvest.month, harvest.day)
          .difference(DateTime.utc(when.year, when.month, when.day))
          .inDays;
      final date = DateFormat.yMMMd(text.localeName).format(harvest);
      final crop = reminder.crop.trim();

      Future<void> schedule(AndroidScheduleMode mode) => _plugin.zonedSchedule(
            id: id,
            title: text.harvestReminderTitle(days < 0 ? 0 : days),
            body: [
              reminder.farmName,
              if (crop.isNotEmpty) crop,
              date,
            ].join(' · '),
            scheduledDate: when,
            notificationDetails: _details(),
            androidScheduleMode: mode,
            payload: reminder.toPayload(),
          );
      try {
        await schedule(AndroidScheduleMode.exactAllowWhileIdle);
      } catch (_) {
        // The phone may not allow exact alarms. A little late is fine.
        try {
          await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
        } catch (e) {
          debugPrint('Failed to schedule harvest reminder: $e');
        }
      }
    }
  }

  Future<void> clearAll() async {
    await initialize();
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }

  /// One message right now, so the person sees that reminders arrive.
  Future<void> showTest() async {
    await initialize();
    if (kIsWeb) return;
    await _plugin.show(
      id: 0x7ffffffe,
      title: AppText.now.reminderTestTitle,
      body: AppText.now.reminderTestBody,
      notificationDetails: _details(),
    );
  }

  static NotificationDetails _details() => NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          AppText.now.syncHarvestReminders,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      );
}

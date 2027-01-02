import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/l10n/app_text.dart';
import '../../data/models/harvest_reminder.dart';
import '../../l10n/app_localizations.dart';
import 'harvest_plan.dart';

/// Local notifications for harvest reminders (5 days before harvest by default).
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  static const _channelId = 'harvest_reminders';
  static const _notificationHour = 9;
  static const _toldKey = 'harvests_told';
  static const _overdueId = 0x7ffffffd;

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

  /// Asked when there is a harvest to remind of, so it is clear what for.
  Future<bool> askPermission() async {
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

  /// One at a time: the app may ask again while the last answer is being set.
  Future<void> _last = Future.value();

  /// Sets the messages for the coming harvests. Returns how many of them the
  /// phone had not heard of before.
  Future<int> syncHarvestReminders(List<HarvestReminder> reminders) {
    final sync = _last.then((_) => _sync(reminders));
    _last = sync.then((_) {}, onError: (_) {});
    return sync;
  }

  Future<int> _sync(List<HarvestReminder> reminders) async {
    await initialize();
    if (kIsWeb) return 0;

    final prefs = await SharedPreferences.getInstance();
    final now = tz.TZDateTime.now(tz.local);
    final plan = HarvestPlan.from(
      reminders,
      told: _told(prefs),
      now: now,
      morningOf: (day) => tz.TZDateTime(
        tz.local,
        day.year,
        day.month,
        day.day,
        _notificationHour,
      ),
    );
    // Those already on the screen stay there until they are read.
    await _plugin.cancelAllPendingNotifications();
    for (final message in plan.messages) {
      await _tell(message, now);
    }
    await prefs.setString(_toldKey, jsonEncode(plan.told));
    return plan.added;
  }

  Future<void> _tell(HarvestMessage message, tz.TZDateTime now) async {
    final at = message.at as tz.TZDateTime?;
    final (:title, :body) = harvestWords(message, at ?? now, AppText.now);
    final payload = message.farms.first.toPayload();
    if (at == null) {
      await _plugin.show(
        id: _overdueId,
        title: title,
        body: body,
        notificationDetails: _details(),
        payload: payload,
      );
      return;
    }

    Future<void> schedule(AndroidScheduleMode mode) => _plugin.zonedSchedule(
          id: at.year * 10000 + at.month * 100 + at.day,
          title: title,
          body: body,
          scheduledDate: at,
          notificationDetails: _details(),
          androidScheduleMode: mode,
          payload: payload,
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

  /// One farm by its name, more of them by their number.
  @visibleForTesting
  static ({String title, String body}) harvestWords(
    HarvestMessage message,
    DateTime shown,
    AppLocalizations text,
  ) {
    final farms = message.farms;
    if (farms.length > 1) {
      final names = farms.take(3).map((f) => f.farmName).join(', ');
      return (
        title: text.farmsReadyThisWeek(farms.length),
        body: farms.length > 3
            ? text.namesAndMore(names, farms.length - 3)
            : names,
      );
    }
    final farm = farms.single;
    final harvest = farm.harvestDate;
    // Counted from the day it is shown, not the day it is set.
    final days = DateTime.utc(harvest.year, harvest.month, harvest.day)
        .difference(DateTime.utc(shown.year, shown.month, shown.day))
        .inDays;
    final crop = farm.crop.trim();
    return (
      title: text.harvestReminderTitle(days < 0 ? 0 : days),
      body: [
        farm.farmName,
        if (crop.isNotEmpty) crop,
        DateFormat.yMMMd(text.localeName).format(harvest),
      ].join(' · '),
    );
  }

  static Map<String, int> _told(SharedPreferences prefs) {
    try {
      final saved = jsonDecode(prefs.getString(_toldKey) ?? '{}') as Map;
      return saved.cast<String, int>();
    } catch (_) {
      return {};
    }
  }

  Future<void> clearAll() async {
    await initialize();
    if (kIsWeb) return;
    await _plugin.cancelAll();
    // Messages that had not come yet must be set again at the next sign-in.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _toldKey,
      jsonEncode(HarvestPlan.shown(_told(prefs), DateTime.now())),
    );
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

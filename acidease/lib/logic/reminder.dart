import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';

/// Daily "finish dinner by" reminder. Local notification only; no server.
class Reminder {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _id = 830;

  static Future<void> init() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Reminder init failed: $e');
    }
  }

  /// Schedules (or cancels) the reminder to match [s].
  static Future<void> apply(Settings s) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _id);
      if (!s.reminderOn || !s.onboarded) return;
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      final now = DateTime.now();
      var at = DateTime(now.year, now.month, now.day, s.dinnerMinutes ~/ 60, s.dinnerMinutes % 60);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      // The Philippines has no daylight saving, so a fixed UTC time repeats correctly every day.
      await _plugin.zonedSchedule(
        id: _id,
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        title: 'Time to finish dinner',
        body: 'Eating now leaves 2½ hours before bed. Lito says good luck tonight!',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'dinner',
            'Dinner reminder',
            channelDescription: 'Daily reminder to finish dinner before bed',
            importance: Importance.defaultImportance,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Reminder schedule failed: $e');
    }
  }
}

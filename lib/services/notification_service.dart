import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Thin wrapper around `flutter_local_notifications`.
///
/// Supports immediate notifications and daily repeating reminders at a chosen
/// time. Callers pass plain hour/minute values so nothing here depends on
/// Flutter's widget layer.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'medai_reminders',
        'MedAI reminders',
        channelDescription: 'Health and habit reminders from MedAI',
        importance: Importance.high,
        priority: Priority.high,
      );

  /// Initialises the plugin and the timezone database. Safe to call repeatedly.
  static Future<void> init() async {
    if (_initialized) return;
    const AndroidInitializationSettings android = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const InitializationSettings settings = InitializationSettings(
      android: android,
    );
    try {
      await _plugin.initialize(settings: settings);
      tzdata.initializeTimeZones();
      final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (error) {
      debugPrint('NotificationService.init failed: $error');
    }
    _initialized = true;
  }

  /// Requests the Android 13+ notification permission. Returns whether granted.
  static Future<bool> requestPermission() async {
    await init();
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final bool? granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Immediately shows a notification.
  static Future<void> showNow({
    required String title,
    required String body,
    int id = 0,
  }) async {
    await init();
    if (!_supported) {
      debugPrint('Notifications are only wired for Android/iOS in this build.');
      return;
    }
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _androidDetails),
    );
  }

  /// Schedules a reminder that repeats every day at [hour]:[minute].
  static Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    await init();
    if (!_supported) return;
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: _nextInstanceOf(hour, minute),
        notificationDetails: const NotificationDetails(
          android: _androidDetails,
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (error) {
      debugPrint('NotificationService.scheduleDaily failed: $error');
    }
  }

  /// Cancels the reminder with [id].
  static Future<void> cancel({required int id}) async {
    await init();
    try {
      await _plugin.cancel(id: id);
    } catch (error) {
      debugPrint('NotificationService.cancel failed: $error');
    }
  }

  static bool get _supported =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

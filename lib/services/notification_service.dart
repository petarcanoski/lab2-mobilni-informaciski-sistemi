import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Formats a time as `HH:mm` (24-hour clock).
String formatTimeOfDay(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// Lets a notification (local or push) ask the app to open the random recipe.
///
/// A tap can arrive before the app has registered its handler (e.g. when the
/// tap launched the app), so the request is remembered until then.
mixin OpensRandomRecipe {
  VoidCallback? _openHandler;
  bool _openPending = false;

  set onOpenRandomRecipe(VoidCallback? handler) {
    _openHandler = handler;
    if (handler != null && _openPending) {
      _openPending = false;
      handler();
    }
  }

  @protected
  void requestOpenRandomRecipe() {
    final handler = _openHandler;
    if (handler != null) {
      handler();
    } else {
      _openPending = true;
    }
  }
}

/// The daily "recipe of the day" reminder.
///
/// Abstract so that tests can use a fake instead of the real plugin.
abstract class NotificationService with OpensRandomRecipe {
  /// Whether notifications work on this platform (Android in this app).
  bool get isSupported;

  bool get reminderEnabled;

  /// The time of day of the reminder (09:00 until the user picks one).
  TimeOfDay get reminderTime;

  /// Asks the user for permission to show notifications (Android 13+).
  Future<bool> requestPermission();

  /// Saves the settings and (re)schedules or cancels the daily reminder.
  Future<void> setDailyReminder({required bool enabled, TimeOfDay? time});

  /// Whether the reminder can fire at the exact minute (see
  /// [requestExactAlarms]); otherwise Android may deliver it a bit later.
  Future<bool> canScheduleExact();

  /// Opens the system screen where the user can allow exact alarms.
  Future<void> requestExactAlarms();

  /// Shows a notification right away (test button, push in foreground).
  Future<void> showNow({required String title, required String body});
}

/// [NotificationService] backed by `flutter_local_notifications`.
class LocalNotificationService extends NotificationService {
  static const int dailyReminderId = 1;
  static const int instantNotificationId = 2;
  static const String channelId = 'daily_recipe';
  static const String channelName = 'Рецепт на денот';
  static const String payloadRandomRecipe = 'random_recipe';
  static const String reminderTitle = '🍽️ Рецепт на денот';
  static const String reminderBody =
      'Отвори ја апликацијата и види го денешниот случаен рецепт!';

  static const String _enabledKey = 'reminder_enabled';
  static const String _hourKey = 'reminder_hour';
  static const String _minuteKey = 'reminder_minute';

  final SharedPreferences _prefs;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  LocalNotificationService(this._prefs);

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  bool get reminderEnabled => _prefs.getBool(_enabledKey) ?? false;

  @override
  TimeOfDay get reminderTime => TimeOfDay(
    hour: _prefs.getInt(_hourKey) ?? 9,
    minute: _prefs.getInt(_minuteKey) ?? 0,
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static const String channelDescription =
      'Дневен потсетник за случајниот рецепт на денот';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_recipe',
      color: Color(0xFFFF5722),
    ),
  );

  /// Sets up the plugin and the local time zone, handles a tap that launched
  /// the app, and re-schedules a saved reminder. Never throws.
  Future<void> init() async {
    if (!isSupported || _initialized) return;
    try {
      await _initTimeZone();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_recipe'),
        ),
        onDidReceiveNotificationResponse: _onTap,
      );
      _initialized = true;

      // Create the channel up front: Firebase push messages are delivered to
      // it too (see default_notification_channel_id in AndroidManifest.xml).
      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.high,
        ),
      );

      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch != null &&
          launch.didNotificationLaunchApp &&
          launch.notificationResponse != null) {
        _onTap(launch.notificationResponse!);
      }

      // The time zone may have changed since it was scheduled.
      if (reminderEnabled) await _schedule(reminderTime);
    } catch (error, stackTrace) {
      debugPrint('Notifications: init failed: $error\n$stackTrace');
    }
  }

  Future<void> _initTimeZone() async {
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (error) {
      debugPrint('Notifications: unknown time zone, using UTC ($error)');
    }
  }

  void _onTap(NotificationResponse response) {
    if (response.payload == payloadRandomRecipe) requestOpenRandomRecipe();
  }

  @override
  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    final android = _android;
    if (android == null) return false;
    if (await android.areNotificationsEnabled() ?? false) return true;
    return await android.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> setDailyReminder({
    required bool enabled,
    TimeOfDay? time,
  }) async {
    final newTime = time ?? reminderTime;
    await _prefs.setBool(_enabledKey, enabled);
    await _prefs.setInt(_hourKey, newTime.hour);
    await _prefs.setInt(_minuteKey, newTime.minute);

    if (!_initialized) return;
    if (enabled) {
      await _schedule(newTime);
    } else {
      await _plugin.cancel(id: dailyReminderId);
    }
  }

  @override
  Future<bool> canScheduleExact() async {
    if (!_initialized) return false;
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<void> requestExactAlarms() async {
    if (!_initialized) return;
    await _android?.requestExactAlarmsPermission();
    // Re-schedule so the reminder uses exact timing if it was allowed.
    if (reminderEnabled) await _schedule(reminderTime);
  }

  @override
  Future<void> showNow({required String title, required String body}) async {
    if (!_initialized) return;
    await _plugin.show(
      id: instantNotificationId,
      title: title,
      body: body,
      notificationDetails: _details,
      payload: payloadRandomRecipe,
    );
  }

  Future<void> _schedule(TimeOfDay time) async {
    final exact = await canScheduleExact();
    final firstTime = nextInstanceOf(time, tz.TZDateTime.now(tz.local));
    await _plugin.zonedSchedule(
      id: dailyReminderId,
      title: reminderTitle,
      body: reminderBody,
      scheduledDate: firstTime,
      notificationDetails: _details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      // Repeat every day at the same time.
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payloadRandomRecipe,
    );
    debugPrint(
      'Notifications: daily reminder at ${formatTimeOfDay(time)} '
      '(first: $firstTime, exact: $exact)',
    );
  }

  /// The next moment the clock shows [time]: today if it is still ahead,
  /// otherwise tomorrow.
  static tz.TZDateTime nextInstanceOf(TimeOfDay time, tz.TZDateTime now) {
    var scheduled = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

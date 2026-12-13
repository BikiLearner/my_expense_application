import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static void Function(String payload)? onNotificationTap;


  static Future<void> init() async {
    tz_data.initializeTimeZones();
    const androidSettings = AndroidInitializationSettings('notification_icon');
    const settings = InitializationSettings(android: androidSettings);
    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) onNotificationTap?.call(payload);
      },
    );
  }

  static Future<void> requestExactAlarmPermission() async {
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestExactAlarmsPermission();
  }

  static Future<void> showProgress(
    int id,
    int progress,
    int max,
    String title,
    String body,
  ) async {
    final androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'export_channel',
      'Data Exports',
      channelDescription: 'Notifications for data export progress',
      importance: Importance.low,
      priority: Priority.low,
      showProgress: true,
      maxProgress: max,
      progress: progress,
      onlyAlertOnce: true,
      icon: 'notification_icon', // ✅ REQUIRED
    );

    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: androidPlatformChannelSpecifics,
      ),
    );
  }

  static Future<void> showCompletion(
    int id,
    String title,
    String body,
    String? payload,
  ) async {
    final androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'export_channel',
      'Data Exports',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'notification_icon', // ✅ REQUIRED
    );

    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: androidPlatformChannelSpecifics,
      ),
      payload: payload,
    );
  }

  // 1. Request notification permission
  static Future<bool> requestPermission() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    final result = await android?.requestNotificationsPermission();

    return result ?? false;
  }

  static Future<void> schedulePaymentReminder({
    required int id,
    required String title,
    required String body,
    required DateTime dueAt,
    required String timezoneId,
    required String payload,
    bool isAlarm = false,
  }) async {
    final location = tz.getLocation(timezoneId);
    final scheduledDate = tz.TZDateTime(
        location, dueAt.year, dueAt.month, dueAt.day, dueAt.hour, dueAt.minute);

    if (scheduledDate.isBefore(tz.TZDateTime.now(location))) {
      throw ArgumentError('Reminder date must be in the future.');
    }

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        isAlarm ? 'payment_alarm_channel' : 'payment_reminder_channel',
        isAlarm ? 'Payment Alarms' : 'Payment Reminders',
        channelDescription: 'Payment due date reminders',
        importance: isAlarm ? Importance.max : Importance.high,
        priority: isAlarm ? Priority.max : Priority.high,
        playSound: true,
        enableVibration: isAlarm,
        category: isAlarm ? AndroidNotificationCategory.alarm : null,
        audioAttributesUsage:
        isAlarm ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
        icon: 'notification_icon',
      ),
    );

    Future<void> schedule(AndroidScheduleMode mode) => _notifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: mode,
      payload: payload,
    );

    try {
      await schedule(isAlarm
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle);
    } on PlatformException catch (e) {
      // Android 14 refuses exact alarms until the user allows them
      if (e.code != 'exact_alarms_not_permitted') rethrow;
      await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }


// 2. Schedule a payment reminder



// 3. Cancel a scheduled payment reminder
  static Future<void> cancelPaymentReminder(int id) async {
    await _notifications.cancel(id: id);
  }


// 4. Show an immediate payment reminder
  static Future<void> showPaymentReminderNow({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool isAlarm = false,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      isAlarm ? 'payment_alarm_channel' : 'payment_reminder_channel',
      isAlarm ? 'Payment Alarms' : 'Payment Reminders',
      channelDescription: 'Payment due date reminders',
      importance: isAlarm ? Importance.max : Importance.high,
      priority: isAlarm ? Priority.max : Priority.high,
      playSound: true,
      enableVibration: isAlarm,
      icon: 'notification_icon',
    );

    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: androidDetails,
      ),
      payload: payload,
    );
  }


// 5. Get all pending scheduled notifications
  static Future<List<PendingNotificationRequest>>
  getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }
}

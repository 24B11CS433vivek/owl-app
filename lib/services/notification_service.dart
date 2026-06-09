import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  NotificationService._init();

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
    await _createChannels();
  }

  Future<void> _createChannels() async {
    const reminder = AndroidNotificationChannel(
      'reminders',
      'Reminders',
      description: 'Owl reminder notifications',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    const screentime = AndroidNotificationChannel(
      'screentime',
      'Screen Time',
      description: 'Screen time warnings',
      importance: Importance.high,
    );
    final plugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await plugin?.createNotificationChannel(reminder);
    await plugin?.createNotificationChannel(screentime);
  }

  void _onNotificationTap(NotificationResponse response) {}

  Future<void> showReminderNotification({
    required int id,
    required String title,
    required String message,
  }) async {
    const details = AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Owl reminder notifications',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
    );
    await _notifications.show(
      id, title, message,
      const NotificationDetails(android: details),
    );
  }

  Future<void> showScreenTimeWarning({
    required String appName,
    required int minutesLeft,
  }) async {
    const details = AndroidNotificationDetails(
      'screentime',
      'Screen Time',
      channelDescription: 'Screen time warnings',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _notifications.show(
      9999,
      '⚠️ Screen Time Warning',
      '$appName — $minutesLeft minutes left!',
      const NotificationDetails(android: details),
    );
  }

  Future<void> cancelNotification(int id) async =>
      await _notifications.cancel(id);

  Future<void> cancelAll() async => await _notifications.cancelAll();
}

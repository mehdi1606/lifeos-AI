import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  static const String _dailyReminderKey = 'daily_reminder_enabled';
  static const String _dailyReminderTimeKey = 'daily_reminder_time';
  static const int _dailyReminderId = 1;
  static const int _taskReminderId = 100;

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request permissions on iOS
    await _notifications
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

    // Request permissions on Android 13+
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap
    // You can navigate to specific screens based on payload
    final payload = response.payload;
    if (payload != null) {
      // Handle navigation based on payload
      debugPrint('Notification tapped with payload: $payload');
    }
  }

  // Show immediate notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'lifeos_general',
      'General Notifications',
      channelDescription: 'General app notifications',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(id, title, body, details, payload: payload);
  }

  // Show task completion notification
  Future<void> showTaskCompletedNotification(String taskTitle) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: 'Task Completed! 🎉',
      body: 'Great job completing "$taskTitle"',
      payload: 'task_completed',
    );
  }

  // Show milestone achieved notification
  Future<void> showMilestoneNotification(String milestoneName) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: 'Milestone Achieved! 🏆',
      body: 'You\'ve completed: $milestoneName',
      payload: 'milestone_achieved',
    );
  }

  // Show streak notification
  Future<void> showStreakNotification(int streakDays) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '$streakDays Day Streak! 🔥',
      body: 'Keep up the amazing work!',
      payload: 'streak',
    );
  }

  // Schedule daily reminder
  Future<void> scheduleDailyReminder(TimeOfDay time) async {
    await cancelDailyReminder();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dailyReminderKey, true);
    await prefs.setInt(_dailyReminderTimeKey, time.hour * 60 + time.minute);

    const androidDetails = AndroidNotificationDetails(
      'lifeos_daily_reminder',
      'Daily Reminder',
      channelDescription: 'Daily reminder to check your tasks',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule using zonedSchedule for better timezone handling
    // For simplicity, we'll use a periodic notification
    // In production, you'd want to use proper timezone handling

    await _notifications.periodicallyShow(
      _dailyReminderId,
      'Time to check your goals! 🎯',
      'Review your tasks and make progress today',
      RepeatInterval.daily,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'daily_reminder',
    );
  }

  // Cancel daily reminder
  Future<void> cancelDailyReminder() async {
    await _notifications.cancel(_dailyReminderId);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dailyReminderKey, false);
  }

  // Check if daily reminder is enabled
  Future<bool> isDailyReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_dailyReminderKey) ?? false;
  }

  // Get daily reminder time
  Future<TimeOfDay?> getDailyReminderTime() async {
    final prefs = await SharedPreferences.getInstance();
    final minutes = prefs.getInt(_dailyReminderTimeKey);
    if (minutes == null) return null;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  // Schedule task reminder
  Future<void> scheduleTaskReminder({
    required int taskId,
    required String taskTitle,
    required DateTime dueDate,
    Duration reminderBefore = const Duration(hours: 1),
  }) async {
    final reminderTime = dueDate.subtract(reminderBefore);

    if (reminderTime.isBefore(DateTime.now())) return;

    const androidDetails = AndroidNotificationDetails(
      'lifeos_task_reminder',
      'Task Reminders',
      channelDescription: 'Reminders for upcoming tasks',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Note: In a real app, you'd use zonedSchedule with proper timezone handling
    // For now, we'll show an immediate notification as a placeholder
    // You should implement proper scheduling based on your needs

    await _notifications.show(
      _taskReminderId + taskId,
      'Task Reminder ⏰',
      'Don\'t forget: $taskTitle',
      details,
      payload: 'task_reminder_$taskId',
    );
  }

  // Cancel task reminder
  Future<void> cancelTaskReminder(int taskId) async {
    await _notifications.cancel(_taskReminderId + taskId);
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  // Get pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }
}

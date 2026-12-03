import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  String? _lastRiskLevel;

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(settings: settings);

    const channel = AndroidNotificationChannel(
      'tourist_risk_alerts',
      'Tourist Risk Alerts',
      description: 'Notifications about tourist safety risks',
      importance: Importance.max,
      playSound: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  Future<void> showRiskNotification({
    required String level,
    required int score,
    required List<dynamic> reasons,
  }) async {
    final normalizedLevel = level.toUpperCase();

    // Don't repeat the same notification every 30 seconds.
    if (_lastRiskLevel == normalizedLevel) return;

    _lastRiskLevel = normalizedLevel;

    if (normalizedLevel == 'NORMAL') return;

    String title;
    String body;

    switch (normalizedLevel) {
      case 'CAUTION':
        title = 'Safety Caution';
        body = 'Your tourist safety risk is $score/100. Stay alert.';
        break;

      case 'HIGH_RISK':
        title = 'High Risk Detected!';
        body = 'Your safety risk is $score/100. Move to a safer location.';
        break;

      case 'CRITICAL':
        title = 'CRITICAL SAFETY ALERT!';
        body = 'Your risk is $score/100. Contact emergency services if needed.';
        break;

      default:
        return;
    }

    if (reasons.isNotEmpty) {
      body += ' ${reasons.first}';
    }

    await _notifications.show(
      id: 2001,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'tourist_risk_alerts',
          'Tourist Risk Alerts',
          channelDescription: 'Tourist safety risk notifications',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        ),
      ),
    );
  }

  void resetRiskLevel() {
    _lastRiskLevel = null;
  }
}

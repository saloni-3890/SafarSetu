import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_options.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/emergency_contacts_screen.dart';
import 'screens/ai_companion_screen.dart';
import 'services/notification_service.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// ================= SOS NOTIFICATION CHANNEL =================

const AndroidNotificationChannel sosChannel = AndroidNotificationChannel(
  'sos_alerts',
  'SOS Alerts',
  description: 'Emergency SOS notifications',
  importance: Importance.max,
  playSound: true,
);

// ================= FCM BACKGROUND HANDLER =================

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('FCM BACKGROUND MESSAGE: ${message.messageId}');
}

// ================= MAIN =================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialization
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Local notification initialization
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

  const initializationSettings = InitializationSettings(
    android: androidSettings,
  );

  await flutterLocalNotificationsPlugin.initialize(
    settings: initializationSettings,
  );

  // Existing SOS notification channel
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(sosChannel);

  // Tourist risk notification service
  await NotificationService.instance.initialize();

  // FCM background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Request notification permission
  final messaging = FirebaseMessaging.instance;

  final settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  debugPrint('FCM PERMISSION: ${settings.authorizationStatus}');

  // Get FCM token for debugging.
  // Actual registration happens after successful login.
  final token = await messaging.getToken();

  debugPrint('FCM TOKEN: $token');

  // ================= FOREGROUND FCM MESSAGES =================

  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    debugPrint('FCM FOREGROUND MESSAGE: ${message.messageId}');

    final notification = message.notification;

    if (notification == null) return;

    final isRiskAlert = message.data['type']?.toString() == 'TOURIST_RISK';

    await flutterLocalNotificationsPlugin.show(
      id: notification.hashCode,
      title:
          notification.title ??
          (isRiskAlert ? 'TOURIST RISK ALERT' : 'SOS ALERT'),
      body: notification.body ?? 'New safety notification received',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          isRiskAlert ? 'authority_risk_alerts' : 'sos_alerts',
          isRiskAlert ? 'Authority Risk Alerts' : 'SOS Alerts',
          channelDescription: isRiskAlert
              ? 'High-risk tourist safety notifications'
              : 'Emergency SOS notifications',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        ),
      ),
    );
  });

  debugPrint('ABOUT TO RUN APP');

  runApp(const SheShieldApp());

  debugPrint('RUN APP CALLED');
}

// ================= APPLICATION =================

class SheShieldApp extends StatelessWidget {
  const SheShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SheShield AI',

      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink),
      ),

      home: const MainNavigationScreen(),

      routes: {
        '/emergency-contacts': (context) => const EmergencyContactsScreen(),
        '/ai-companion': (context) => const AiCompanionScreen(),
      },
    );
  }
}

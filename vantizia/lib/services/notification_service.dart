import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  // ✅ Initialize with a callback to send data to your Provider
  Future<void> initialize(Function(String title, String body) onNotificationReceived) async {
    if (_isInitialized) return;

    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
    DarwinInitializationSettings();

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(initSettings);
    await _setupFirebaseMessaging(onNotificationReceived);

    _isInitialized = true;
  }

  Future<void> _setupFirebaseMessaging(Function(String title, String body) onNotificationReceived) async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // 1. App is OPEN (Foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        final title = message.notification?.title ?? 'إشعار جديد';
        final body = message.notification?.body ?? '';

        // Show banner
        showNotification(title: title, body: body);
        // Add to UI list
        onNotificationReceived(title, body);
      }
    });

    // 2. App is in BACKGROUND and user taps the notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      if (message.notification != null) {
        onNotificationReceived(
            message.notification?.title ?? 'إشعار جديد',
            message.notification?.body ?? ''
        );
      }
    });

    // 3. App is TERMINATED and user taps the notification to open it
    RemoteMessage? initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null && initialMessage.notification != null) {
      // Delay slightly to ensure Provider is ready
      Future.delayed(const Duration(seconds: 1), () {
        onNotificationReceived(
            initialMessage.notification?.title ?? 'إشعار جديد',
            initialMessage.notification?.body ?? ''
        );
      });
    }
  }

  Future<void> showNotification({required String title, required String body}) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'vantzia_channel',
      'Vantzia Notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const NotificationDetails details = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      DateTime.now().millisecond,
      title,
      body,
      details,
    );
  }
}
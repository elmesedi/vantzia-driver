import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  /// [onNotificationReceived]: بيضيف الإشعار لصفحة الإشعارات (من Firebase).
  /// [onOpenNotifications]: بيتنده لما السائق يضغط على إشعار من بره التطبيق
  /// عشان نفتح صفحة الإشعارات.
  Future<void> initialize(
    Function(String title, String body, String? url, String? type) onNotificationReceived, {
    void Function()? onOpenNotifications,
  }) async {
    if (_isInitialized) return;

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings();

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      // الضغط على الإشعار المحلي (اللي بنظهره والتطبيق مفتوح/في الخلفية)
      onDidReceiveNotificationResponse: (_) => onOpenNotifications?.call(),
    );
    await _setupFirebaseMessaging(onNotificationReceived, onOpenNotifications);

    _isInitialized = true;
  }

  Future<void> _setupFirebaseMessaging(
    Function(String title, String body, String? url, String? type) onNotificationReceived,
    void Function()? onOpenNotifications,
  ) async {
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
        onNotificationReceived(title, body, message.data['url']?.toString(), message.data['type']?.toString());
      }
    });

    // 2. App is in BACKGROUND and user taps the notification → افتح صفحة الإشعارات
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      if (message.notification != null) {
        onNotificationReceived(
          message.notification?.title ?? 'إشعار جديد',
          message.notification?.body ?? '',
          message.data['url']?.toString(),
          message.data['type']?.toString(),
        );
      }
      onOpenNotifications?.call();
    });

    // 3. App is TERMINATED and user taps the notification to open it
    RemoteMessage? initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      if (initialMessage.notification != null) {
        onNotificationReceived(
          initialMessage.notification?.title ?? 'إشعار جديد',
          initialMessage.notification?.body ?? '',
          initialMessage.data['url']?.toString(),
          initialMessage.data['type']?.toString(),
        );
      }
      // الطلب بيفضل معلّق لحد ما MainScreen تتبني وتستهلكه.
      onOpenNotifications?.call();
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
      DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
      title,
      body,
      details,
      payload: 'open_notifications',
    );
  }
}

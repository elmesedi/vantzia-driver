import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/auth_provider.dart';
import 'providers/location_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/language_provider.dart'; // 👇 Added Language Provider
import 'screens/splash_screen.dart';
import 'utils/app_theme.dart';
import 'services/notification_service.dart';
import 'services/debug_log.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  if (message.notification != null) {
    final prefs = await SharedPreferences.getInstance();
    final String? savedData = prefs.getString('saved_notifications');
    List<dynamic> notificationsList = savedData != null ? jsonDecode(savedData) : [];
    notificationsList.add({
      'title': message.notification?.title ?? 'إشعار جديد',
      'body': message.notification?.body ?? '',
      if (message.data['url'] != null) 'url': message.data['url'].toString(),
      if (message.data['type'] != null) 'type': message.data['type'].toString(),
      'timestamp': DateTime.now().toIso8601String(),
      'isRead': false,
    });
    await prefs.setString('saved_notifications', jsonEncode(notificationsList));
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // سجل الطلبات: بيشتغل قبل أي حاجة عشان يمسك أي خطأ في الستارت،
  // وبيعمل ملف debug_log.txt في مجلد التطبيق.
  await DebugLog.instance.init();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    DebugLog.instance.error(details.exception, label: 'FlutterError', stackTrace: details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    DebugLog.instance.error(error, label: 'Uncaught', stackTrace: stack);
    return false;
  };

  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  final notificationProvider = NotificationProvider();
  await NotificationService().initialize(
    (String title, String body, String? url, String? type) {
      notificationProvider.addFromFirebase(title: title, body: body, url: url, type: type);
    },
    // الضغط على إشعار من بره التطبيق → صفحة الإشعارات
    onOpenNotifications: notificationProvider.requestOpen,
  );

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  runApp(MyApp(notificationProvider: notificationProvider));
}

class MyApp extends StatelessWidget {
  final NotificationProvider notificationProvider;
  const MyApp({super.key, required this.notificationProvider});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()..loadLanguage()), // 👇 Added here
        ChangeNotifierProvider.value(value: notificationProvider),
        ChangeNotifierProxyProvider<AuthProvider, LocationProvider>(
          create: (_) => LocationProvider(),
          update: (_, auth, loc) => loc!..updateAuth(auth),
        ),
      ],
      child: Consumer<LanguageProvider>(
          builder: (context, langProv, child) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'Vantzia Driver',
              theme: AppTheme.lightTheme,
              home: const SplashScreen(),
            );
          }
      ),
    );
  }
}
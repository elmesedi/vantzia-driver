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
  // لو هو نفسه وقع (path_provider مش جاهز مثلاً) بنكمل من غيره،
  // والسجل في الذاكرة بيفضل شغال عادي.
  try {
    await DebugLog.instance.init();
  } catch (e, st) {
    DebugLog.instance.error(e, label: 'DebugLog.init', stackTrace: st);
  }

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    DebugLog.instance.error(details.exception, label: 'FlutterError', stackTrace: details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    DebugLog.instance.error(error, label: 'Uncaught', stackTrace: stack);
    return false;
  };

  // البروفايدر بيتعمل قبل فايربيز وبعيد عن أي try، عشان يبقى موجود
  // مهما فشل اللي بعده، وكمان عشان الإشعارات تتحفظ في نفس النسخة
  // اللي الشاشات بتقرا منها.
  final notificationProvider = NotificationProvider();

  // فايربيز: لو فشل (plist مش متقرأ / إعدادات غلط) بنسجل الخطأ ونكمل.
  // التطبيق بيفتح على شاشة الدخول عادي، والإشعارات بس هي اللي بتتقفل.
  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e, st) {
    DebugLog.instance.error(e, label: 'Firebase.initializeApp', stackTrace: st);
  }

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  // runApp بره أي try: التطبيق بيفتح مهما فشل من اللي فوق.
  runApp(MyApp(notificationProvider: notificationProvider));

  // إعداد الإشعارات بعد أول فريم، ومش بنستناه (مفيش await):
  // على iOS أول خطوة فيه بتطلب إذن الإشعارات من المستخدم، والطلب ده
  // لو اتعمل قبل runApp بيقعد مستني من غير ما يظهر أي حاجة على الشاشة
  // (شاشة بيضا من أول لحظة). دلوقتي الشاشة موجودة الأول، والطلب بيظهر فوقها.
  if (firebaseReady) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startNotifications(notificationProvider);
    });
  } else {
    DebugLog.instance.info('START: Firebase مش جاهز — إعداد الإشعارات اتخطى.');
  }
}

/// إعداد الإشعارات (FCM + الإشعارات المحلية) بعد ما التطبيق يفتح.
/// كل خطوة في try لوحدها: أي واحدة تفشل بتتسجل والباقي بيكمل،
/// ومفيش حاجة هنا بتمنع التطبيق من الشغل.
Future<void> _startNotifications(NotificationProvider notificationProvider) async {
  try {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e, st) {
    DebugLog.instance.error(e, label: 'FirebaseMessaging.onBackgroundMessage', stackTrace: st);
  }

  try {
    await NotificationService().initialize(
      (String title, String body, String? url, String? type) {
        notificationProvider.addFromFirebase(title: title, body: body, url: url, type: type);
      },
      // الضغط على إشعار من بره التطبيق → صفحة الإشعارات
      onOpenNotifications: notificationProvider.requestOpen,
    );
  } catch (e, st) {
    DebugLog.instance.error(e, label: 'NotificationService.initialize', stackTrace: st);
  }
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
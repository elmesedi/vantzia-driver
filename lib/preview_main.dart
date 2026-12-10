// ⚠️ ملف المعاينة (preview) — مش جزء من التطبيق ومش بيتحسب في الـ APK.
// الغرض منه: نشغّل الشاشات ببيانات تجريبية ونصوّرها من نسخة ويب حقيقية.
//
// الاستخدام: افتح index.html?v=list | allread | empty | detail | detail_nolink
//            | debug | debug_text
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/language_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/debug_log_screen.dart';
import 'screens/notification_detail_screen.dart';
import 'screens/notifications_screen.dart';
import 'services/debug_log.dart';
import 'utils/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DebugLog.fileLoggingEnabled = false; // المعاينة مش بتكتب ملف
  runApp(const PreviewApp());
}

List<NotificationModel> _seed() {
  final now = DateTime.now();
  return [
    NotificationModel(
      id: 'n1',
      title: 'تم إسناد رحلة جديدة لك',
      body: 'رحلة #4821 من مطار القاهرة الدولي إلى مدينة نصر. معاد الانطلاق 10:30 ص، برجاء التأكيد قبل 15 دقيقة من الموعد.',
      timestamp: now.subtract(const Duration(minutes: 4)),
      url: 'https://vantzia.com/driver/trips/4821',
      type: 'trip_assigned',
    ),
    NotificationModel(
      id: 'n2',
      title: 'تم تحويل مستحقاتك',
      body: 'تم تحويل 2,450 ج.م لحسابك البنكي مقابل رحلات الأسبوع الماضي. الرصيد المتبقي 380 ج.م.',
      timestamp: now.subtract(const Duration(hours: 2, minutes: 20)),
      type: 'payment',
    ),
    NotificationModel(
      id: 'n3',
      title: 'تذكير: فحص السيارة الدوري',
      body: 'فاضل 3 أيام على موعد فحص السيارة، برجاء حجز موعد في أقرب مركز خدمة معتمد.',
      timestamp: now.subtract(const Duration(hours: 6)),
      type: 'reminder',
    ),
    NotificationModel(
      id: 'n4',
      title: 'تم إلغاء الرحلة #4790',
      body: 'العميل ألغى الرحلة قبل موعدها بساعة، ومفيش أي خصم على حسابك.',
      timestamp: now.subtract(const Duration(hours: 27)),
      url: 'https://vantzia.com/driver/trips/4790',
      type: 'trip_cancelled',
      isRead: true,
    ),
    NotificationModel(
      id: 'n5',
      title: 'تحديث جديد للتطبيق',
      body: 'نسخة 1.0.0+101 فيها تحسينات في الإشعارات وسرعة فتح الصفحات، حدّث من المتجر.',
      timestamp: now.subtract(const Duration(days: 3, hours: 4)),
      isRead: true,
    ),
  ];
}

/// بيانات تجريبية لشاشة الديبج (مش من حساب حد — عشان الصورة توضّح الشكل).
void _seedLog() {
  final log = DebugLog.instance;
  log.clear();
  log.info('LOGIN: base=https://www.vantzia.com | company_code=PAUBZ6RE8G | companyApiBase=(لسه) | محاولات=1');
  log.request(
    method: 'POST',
    url: 'https://www.vantzia.com/api/v1/driver/login',
    body: '{"company_code":"PAUBZ6RE8G","email":"driver11@vantzia.com","password":"***"}',
  );
  log.response(
    statusCode: 200,
    durationMs: 412,
    body: '{"status":1,"access_token":"***","webview_url":"https://www.vantzia.com/driver/webview-auth?token=***&lang=ar"}',
  );
  log.request(method: 'GET', url: 'https://www.vantzia.com/api/v1/driver/menu?lang=ar');
  log.response(
    statusCode: 200,
    durationMs: 233,
    body: '{"status":1,"menu":[{"key":"trips","title":"رحلاتي","url":"https://www.vantzia.com/driver/trips"},{"key":"inbox","title":"الإشعارات"}]}',
  );
  log.web('open https://www.vantzia.com/driver/webview-auth?token=***&lang=ar');
  log.web('loaded https://www.vantzia.com/driver/webview-auth?token=***&lang=ar');
  log.web(
    'page {"href":"https://www.vantzia.com/driver/webview-auth?token=***&lang=ar","title":"403",'
    '"text":"هذا المديول غير متاح في خطتك الحالية، برجاء التواصل مع الإدارة."}',
  );
  log.web('status HTTP 403  https://www.vantzia.com/driver/webview-auth');
  log.error('Connection error: Failed host lookup: www.vantzia.com', label: 'API');
}

class PreviewApp extends StatelessWidget {
  const PreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    final variant = Uri.base.queryParameters['v'] ?? 'list';

    final List<NotificationModel> items;
    switch (variant) {
      case 'empty':
        items = [];
        break;
      case 'allread':
        items = [for (final n in _seed()) n..isRead = true];
        break;
      default:
        items = _seed();
    }

    final provider = NotificationProvider(initial: items, autoLoad: false);
    final langProv = LanguageProvider();

    if (variant == 'debug' || variant == 'debug_text') _seedLog();

    Widget home;
    switch (variant) {
      case 'detail':
        home = const NotificationDetailScreen(notificationId: 'n1');
        break;
      case 'detail_nolink':
        home = const NotificationDetailScreen(notificationId: 'n2');
        break;
      case 'debug':
        home = const DebugLogScreen();
        break;
      case 'debug_text':
        home = const DebugLogScreen(startInTextMode: true);
        break;
      default:
        home = _PreviewShell(unread: provider.unreadCount);
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(value: langProv),
        ChangeNotifierProvider<NotificationProvider>.value(value: provider),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Vantzia preview',
        theme: AppTheme.lightTheme,
        home: home,
      ),
    );
  }
}

/// نسخة مبسطة من هيدر MainScreen (نفس المقاسات والألوان) عشان المعاينة
/// تبان زي ما الشاشة بتظهر جوه التطبيق بالظبط.
class _PreviewShell extends StatelessWidget {
  final int unread;
  const _PreviewShell({required this.unread});

  @override
  Widget build(BuildContext context) {
    final langProv = Provider.of<LanguageProvider>(context);
    return Directionality(
      textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        body: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppTheme.dividerColor)),
              ),
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: 64,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 12, end: 12),
                    child: Row(
                      children: [
                        _hbtn(Icons.menu_rounded, badge: unread),
                        const SizedBox(width: 12),
                        Image.asset('assets/vantzia_logo_on_light.png', height: 26, fit: BoxFit.contain),
                        const SizedBox(width: 10),
                        Container(width: 1, height: 22, color: const Color(0xFFDCDFEB)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            langProv.t('notifications'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF4A4F68)),
                          ),
                        ),
                        _hbtn(Icons.refresh_rounded),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Expanded(child: NotificationsScreen()),
          ],
        ),
      ),
    );
  }

  Widget _hbtn(IconData icon, {int badge = 0}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppTheme.darkBg,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(width: 44, height: 44, child: Icon(icon, color: AppTheme.primaryColor, size: 22)),
        ),
        if (badge > 0)
          PositionedDirectional(
            top: -4,
            end: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.accent,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Text(
                '$badge',
                style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700, height: 1.1),
              ),
            ),
          ),
      ],
    );
  }
}

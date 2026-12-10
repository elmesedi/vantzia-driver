/// تبويبات المنيو السفلي بالترتيب (الأول على اليمين في العربي).
/// [key] هو الاسم اللي ممكن الـ API يرجّعه جوه `urls` لو عايز URL مخصص لكل تاب.
enum AppTab {
  home('home'),
  trips('trips'),
  quickBook('quick_book'),
  notifications('notifications'),
  account('account');

  final String key;
  const AppTab(this.key);
}

class AppConfig {
  // ───────────────────────── الويب ─────────────────────────
  // حسب الـ docs: webview_url = https://<host>/driver/webview-auth?token=..&lang=.. (دخول الويب).
  // باقي التابات = نفس الدومين + webBasePath + مسار التاب.
  // ⚠️ مسار webview-auth موثّق، لكن مسارات التابات تحت (tabPaths) لسه تخمين، عدّلها على الصفحات الفعلية.
  static const String webBasePath = '/driver';
  // ───────────────────────── مسارات التابات (WebView) ─────────────────────────
  // لو الـ API رجّع `webview_url` بس، بنركّب URL كل تاب = webview_url + المسار ده.
  // لو الـ API رجّع `urls: { "trips": "...", "quick_book": "..." }` بيتم استخدامه مباشرة.
  // عدّل المسارات دي على حسب الويب عندك.
  static const Map<AppTab, String> tabPaths = {
    AppTab.home: '',
    AppTab.trips: '/trips',
    AppTab.quickBook: '/quick-book',
    AppTab.notifications: '/notifications',
    AppTab.account: '/account',
  };

  // ───────────────────────── الموقع ─────────────────────────
  // الـ docs مفيهاش endpoint لإرسال الموقع. خليتها false (مفيش طلبات بتتبعت).
  // لو عندكم endpoint فعلي: فعّلها وعدّل مساره في ApiService.updateDriverLocation.
  static const bool sendLocation = false;

  // ───────────────────────── Native ولا Web؟ ─────────────────────────
  // true  = شاشة Flutter native
  // false = WebView على الـ URL
  static const Map<AppTab, bool> nativeTabs = {
    AppTab.home: false,
    AppTab.trips: false,
    AppTab.quickBook: false,
    AppTab.notifications: false, // خليها true لو عايز قايمة الإشعارات المحلية (FCM)
    AppTab.account: true, // حسابي = شاشة Native ببيانات السائق من /me (خليها false لو عايزه URL)
  };

  static bool isNative(AppTab tab) => nativeTabs[tab] ?? false;

  // ───────────────────────── TEMP-DEV: دخول مؤقت بدون API ─────────────────────────
  // لإلغائه: خلّي enableDevLogin = false
  // أو امسح/علّق كل الأسطر اللي عليها علامة TEMP-DEV في auth_provider.dart
  static const bool enableDevLogin = true; // TEMP-DEV
  static const String devUser = 'dev'; // TEMP-DEV  (اليوزر نيم)
  static const String devPass = '123456'; // TEMP-DEV (الباسورد)
  static const String devToken = 'dev-token'; // TEMP-DEV
  // الـ URL اللي هيفتح بعد الدخول المؤقت (غيّره لموقعك)
  static const String devWebBase = 'https://demo.vantzia.com/driver'; // TEMP-DEV
}

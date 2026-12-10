/// تبويبات المنيو السفلي بالترتيب (الأول على اليمين في العربي).
/// [key] هو الاسم اللي ممكن الـ API يرجّعه جوه `urls` لو عايز URL مخصص لكل تاب.
///
/// من v1.0.0+101 التابات بقت تتبني من GET /api/v1/driver/menu (شوف MenuParser).
/// الـ enum ده بقى دوره إنه يعرّف التابات المعروفة اللي ليها شاشة Native أو مسار
/// ويب افتراضي، ولسه بيُستخدم كـ fallback لو رد المنيو فاضي أو مش مفهوم.
enum AppTab {
  home('home', 'home'),
  trips('trips', 'my_trips'),
  quickBook('quick_book', 'quick_booking'),
  notifications('notifications', 'notifications'),
  account('account', 'account');

  final String key;

  /// الـ key اللي بيرجع من GET /api/v1/driver/menu.
  final String menuKey;
  const AppTab(this.key, this.menuKey);

  /// يحوّل أي شكل من أشكال الـ key اللي ممكن السيرفر يبعتها
  /// (`My Trips`, `my-trips`, `MY_TRIPS`) لشكل واحد `my_trips`.
  static String normalizeKey(String? raw) {
    if (raw == null) return '';
    var s = raw.trim();
    if (s.isEmpty) return '';
    // /driver/trips أو https://host/driver/trips → trips
    s = s.split('?').first;
    final segs = s.split('/').where((e) => e.trim().isNotEmpty).toList();
    if (segs.isNotEmpty) s = segs.last;
    return s.toLowerCase().replaceAll(RegExp(r'[\s\-]+'), '_');
  }

  /// بيطابق key (أو route) راجع من السيرفر على تاب معروف، أو null لو مش معروف.
  static AppTab? fromKey(String? raw) {
    final k = normalizeKey(raw);
    if (k.isEmpty) return null;
    return TabAliases.map[k];
  }
}

/// أسماء بديلة لكل تاب معروف. أي key راجع من السيرفر يطابق أي اسم هنا
/// بيتم اعتباره نفس التاب (يعني بياخد شاشته الـ Native ومساره الافتراضي).
class TabAliases {
  static const Map<String, AppTab> map = {
    'home': AppTab.home,
    'dashboard': AppTab.home,
    'main': AppTab.home,
    'index': AppTab.home,
    'landing': AppTab.home,
    'trips': AppTab.trips,
    'trip': AppTab.trips,
    'my_trips': AppTab.trips,
    'mytrips': AppTab.trips,
    'my_bookings': AppTab.trips,
    'bookings': AppTab.trips,
    'orders': AppTab.trips,
    'quick_book': AppTab.quickBook,
    'quickbook': AppTab.quickBook,
    'quick_booking': AppTab.quickBook,
    'new_booking': AppTab.quickBook,
    'notifications': AppTab.notifications,
    'notification': AppTab.notifications,
    'alerts': AppTab.notifications,
    'inbox': AppTab.notifications,
    'account': AppTab.account,
    'my_account': AppTab.account,
    'profile': AppTab.account,
    'me': AppTab.account,
  };
}

class AppConfig {
  // ───────────────────────── الويب ─────────────────────────
  // حسب الـ docs: webview_url = https://<host>/driver/webview-auth?token=..&lang=.. (دخول الويب).
  // باقي التابات = نفس الدومين + webBasePath + مسار التاب.
  // ⚠️ مسار webview-auth موثّق، لكن مسارات التابات تحت (tabPaths) لسه تخمين، عدّلها على الصفحات الفعلية.
  static const String webBasePath = '/driver';

  /// صفحات الويب بترجع من المنيو على هوست مش مفعّل عليه المديول (stage)،
  /// بينما نفس التوكن بيفتح على الهوست التاني. فالتبديل بيحصل للهوست ده بس،
  /// ومش بيلمس أي هوست تاني — أي شركة تانية أو أي دومين مختلف بيتفتح زي ما هو.
  /// سيبه فاضي ('') لو عايز تمشي على الهوست اللي راجع من السيرفر.
  static const String webviewHostFrom = 'stage.vantzia.com';
  static const String webviewHostTo = 'www.vantzia.com';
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
    AppTab.notifications: true, // دايماً Native: الإشعارات جاية من Firebase (FCM) ومش من الـ API
    AppTab.account: true, // حسابي = شاشة Native ببيانات السائق من /me (خليها false لو عايزه URL)
  };

  static bool isNative(AppTab tab) => nativeTabs[tab] ?? false;

  // ───────────────────────── أدوات الديبج ─────────────────────────
  /// شاشة "ديبج مود": كل طلب خارج وكل رد داخل + كل حاجة في الـ WebView
  /// (الرابط، كود الرد، ونص الصفحة) كنص تقدر تنسخه.
  ///
  /// خليها `false` قبل ما تنشر نسخة للسواقين: الشاشة دي بتفتح من القائمة الجانبية،
  /// ومن حسابي، ومن الضغط المطوّل على اللوجو، ومن شاشة فشل تحميل الويب.
  static const bool showDebugTools = false;
}

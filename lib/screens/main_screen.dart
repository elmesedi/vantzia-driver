import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/menu_item.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/language_provider.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';
import '../widgets/nav_menu.dart';
import 'webview_screen.dart';
import 'notifications_screen.dart';
import 'account_screen.dart';
import 'login_screen.dart';
import 'debug_log_screen.dart';
import '../widgets/hold_to_open_log.dart';

/// الهيكل Native: هيدر (قائمة + لوجو + تحديث) + Side Menu (Drawer).
/// المحتوى بين الاتنين = WebView لكل تاب (أو شاشة Native حسب AppConfig.nativeTabs).
///
/// التابات نفسها (السفلية + الـ side menu) بقت تتبني من رد
/// GET /api/v1/driver/menu (شوف MenuParser وAuthProvider.menuItems):
///   • العنصر اللي ليه url → WebViewScreen.
///   • العنصر اللي key/route بتاعه معروف وليه شاشة Native → الشاشة دي.
///   • لو المنيو فاضي/مش مفهوم → التابات الافتراضية (AppTab.values) زي الأول.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  /// معرّف التاب المفتوح حالياً (id من عناصر المنيو، مش AppTab).
  String? _currentId;

  /// التابات اللي اتفتحت مرة (الـ WebView بيتحمّل أول ما التاب يتفتح).
  final Set<String> _visited = {};
  final Map<String, GlobalKey<WebTabState>> _webKeys = {};

  StreamSubscription<RemoteMessage>? _fcmSub;
  StreamSubscription<String>? _tokenSub;
  late final NotificationProvider _notifProv;
  String? _lastLang;

  static const Map<AppTab, String> _defaultLabelKeys = {
    AppTab.home: 'home',
    AppTab.trips: 'my_trips',
    AppTab.quickBook: 'quick_book',
    AppTab.notifications: 'notifications',
    AppTab.account: 'my_account',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notifProv = Provider.of<NotificationProvider>(context, listen: false);
    _setupNotificationHandling();
    // الضغط على إشعار من بره التطبيق → افتح صفحة الإشعارات
    _notifProv.addListener(_onOpenNotificationsRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onOpenNotificationsRequest());
  }

  void _onOpenNotificationsRequest() {
    if (!mounted || !_notifProv.openRequested) return;
    _notifProv.consumeOpenRequest();
    _selectTab(AppTab.notifications);
  }

  // لما التطبيق يرجع للمقدمة: نتأكد إن التوكن لسه شغال (24 ساعة)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkSession();
      _notifProv.loadFromPrefs(); // إشعارات وصلت والتطبيق في الخلفية
    }
  }

  Future<void> _checkSession() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final ok = await auth.validateSession();
    if (!ok && mounted) {
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    }
  }

  // لما اللغة تتغير: نحدّث lang في webview_url
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = Provider.of<LanguageProvider>(context).currentLang;
    if (_lastLang != null && lang != _lastLang) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Provider.of<AuthProvider>(context, listen: false).setWebLang(lang);
      });
    }
    _lastLang = lang;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notifProv.removeListener(_onOpenNotificationsRequest);
    _fcmSub?.cancel();
    _tokenSub?.cancel();
    super.dispose();
  }

  void _setupNotificationHandling() {
    final provider = Provider.of<NotificationProvider>(context, listen: false);
    final langProv = Provider.of<LanguageProvider>(context, listen: false);
    // الـ docs: ابعت الـ FCM token بعد الدخول وكل ما يتغير
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _tokenSub = FirebaseMessaging.instance.onTokenRefresh.listen((t) => auth.updateFcmToken(t));
    _fcmSub = FirebaseMessaging.onMessage.listen((message) {
      // أنواع إشعارات الرحلات من الـ API: trip_assigned / trip_cancelled (+ booking_id)
      final type = message.data['type']?.toString();
      final isTrip = type == 'trip_assigned' || type == 'trip_cancelled';
      if (isTrip) {
        final tripsId = _idForTab(AppTab.trips);
        if (tripsId != null) _webKeys[tripsId]?.currentState?.reload(); // حدّث صفحة رحلاتي
      }
      provider.addNotification(
        title: message.notification?.title ?? langProv.t('new_update'),
        body: message.notification?.body ?? langProv.t('check_notifications'),
        url: message.data['url']?.toString(),
        type: type, // نوع الإشعار (trip_assigned / trip_cancelled / ...) → أيقونة الكارت
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message.notification?.title ?? langProv.t('new_update'),
            textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(color: AppTheme.textPrimary)),
        backgroundColor: AppTheme.cardBg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.primaryColor)),
        action: SnackBarAction(
          label: langProv.t('view'),
          textColor: AppTheme.primaryColor,
          onPressed: () => _selectTab(isTrip ? AppTab.trips : AppTab.notifications),
        ),
      ));
    });
  }

  // ───────────────────────── التابات ─────────────────────────

  /// التابات المعروضة: من رد /driver/menu، ما عدا الإشعارات:
  /// تاب الإشعارات دايماً شاشة Native جوه التطبيق (إشعارات Firebase) ومش من الـ API.
  ///  • لو السيرفر باعته: بنحتفظ بمكانه واسمه وأيقونته ونفتحه Native (من غير url).
  ///  • لو مبعتوش: بنضيفه إحنا قبل "حسابي" (أو في الآخر).
  List<AppMenuItem> _tabs(AuthProvider auth, LanguageProvider langProv) {
    final out = <AppMenuItem>[];
    var hasNotif = false;
    for (final i in auth.menuItems) {
      if (i.tab == AppTab.notifications) {
        if (hasNotif) continue;
        hasNotif = true;
        out.add(AppMenuItem(
          id: i.id,
          key: i.key,
          label: i.label.isEmpty ? langProv.t('notifications') : i.label,
          iconName: i.iconName,
          tab: AppTab.notifications,
          forceNative: true,
        ));
      } else {
        out.add(i);
      }
    }
    if (!hasNotif) {
      final local = AppMenuItem(
        id: AppTab.notifications.menuKey,
        key: AppTab.notifications.key,
        label: langProv.t('notifications'),
        tab: AppTab.notifications,
        forceNative: true,
      );
      final accountAt = out.lastIndexWhere((i) => i.tab == AppTab.account);
      if (accountAt >= 0) {
        out.insert(accountAt, local);
      } else {
        out.add(local);
      }
    }
    return out;
  }

  /// شاشة فاضية لما السيرفر يرجّع منيو فاضي: مفيش تابات ومفيش side menu.
  Widget _emptyTabs(LanguageProvider langProv) {
    return Directionality(
      textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.extension_off_rounded, size: 56, color: AppTheme.textSecondary),
                const SizedBox(height: 16),
                Text(
                  langProv.t('no_tabs'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  langProv.isRTL
                      ? 'التابات والقائمة الجانبية بتتبني من رد /driver/menu بس.'
                      : 'Tabs and the side menu come only from /driver/menu.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// التاب المفتوح فعلياً: لو المنيو اتغير والتاب القديم مش موجود
  /// (مثلاً السيرفر شال عنصر) بنرجع لأول تاب بدل ما نقع.
  String _currentIn(List<AppMenuItem> tabs) {
    if (tabs.isEmpty) return '';
    final id = _currentId;
    if (id != null && tabs.any((t) => t.id == id)) return id;
    if (id != null) return tabs.first.id; // التاب القديم اختفى من المنيو → أول تاب
    // أول فتحة: نبدأ من الرئيسية لو موجودة (زي الأول)، وإلا أول تاب في الرد.
    for (final t in tabs) {
      if (t.tab == AppTab.home) return t.id;
    }
    return tabs.first.id;
  }

  String _homeId() {
    final items = Provider.of<AuthProvider>(context, listen: false).menuItems;
    for (final i in items) {
      if (i.tab == AppTab.home) return i.id;
    }
    return AppTab.home.menuKey; // نفس الـ id في التابات الافتراضية
  }

  String? _idForTab(AppTab tab) {
    final items = _tabs(
      Provider.of<AuthProvider>(context, listen: false),
      Provider.of<LanguageProvider>(context, listen: false),
    );
    for (final i in items) {
      if (i.tab == tab) return i.id;
    }
    return null;
  }

  /// فتح شاشة سجل الطلبات (من السايد منيو أو بالضغط المطول على اللوجو).
  void _openDebugLog() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) Navigator.of(context).pop(); // اقفل السايد منيو
    DebugLogScreen.open(context);
  }

  void _select(String id) {
    if (id.isEmpty) return;
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) Navigator.of(context).pop(); // اقفل الـ side menu
    setState(() {
      _currentId = id;
      _visited.add(id);
    });
  }

  /// فتح تاب معروف (للإشعارات وأزرار "العودة للرئيسية").
  void _selectTab(AppTab tab) {
    final id = _idForTab(tab);
    _select(id ?? tab.menuKey);
  }

  GlobalKey<WebTabState> _webKey(String id) => _webKeys.putIfAbsent(id, () => GlobalKey<WebTabState>());

  Future<void> _refresh(AppMenuItem item) async {
    if (item.tab == AppTab.notifications) {
      await _notifProv.loadFromPrefs();
      return;
    }
    if (item.isNativeTab) {
      await Provider.of<AuthProvider>(context, listen: false).fetchMe();
    } else {
      await _webKeys[item.id]?.currentState?.reload();
    }
  }

  Future<bool> _onBack(AppMenuItem current) async {
    if (!current.isNativeTab) {
      final wentBack = await _webKeys[current.id]?.currentState?.goBackIfPossible() ?? false;
      if (wentBack) return false;
    }
    final homeId = _homeId();
    if (current.id != homeId) {
      _select(homeId);
      return false;
    }
    return true;
  }

  Widget _buildTab(AppMenuItem item, AuthProvider auth, String currentId) {
    // الـ WebView بيتحمّل أول ما التاب يتفتح (أو لو هو المفتوح حالياً)
    if (!_visited.contains(item.id) && item.id != currentId) return const SizedBox.shrink();

    if (item.isNativeTab) {
      switch (item.tab) {
        case AppTab.account:
          return AccountScreen(onGoHome: () => _select(_homeId()));
        case AppTab.notifications:
          return const NotificationsScreen();
        default:
          break; // تاب معروف بس مفيش له شاشة Native → نكمّل WebView
      }
    }

    final url = auth.urlForItem(item);
    if (url.isEmpty) return UnavailableTab(label: item.label);
    return WebTab(key: _webKey(item.id), url: url);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final langProv = Provider.of<LanguageProvider>(context);
    final unread = context.watch<NotificationProvider>().unreadCount;

    final tabs = _tabs(auth, langProv);
    if (tabs.isEmpty) return _emptyTabs(langProv);
    final currentId = _currentIn(tabs);
    final current = tabs.firstWhere((t) => t.id == currentId, orElse: () => tabs.first);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark),
      child: WillPopScope(
        onWillPop: () async {
          if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
            Navigator.of(context).pop();
            return false;
          }
          return _onBack(current);
        },
        child: Directionality(
          textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: AppTheme.darkBg,
            resizeToAvoidBottomInset: false,
            drawer: AppSideMenu(
              items: tabs,
              currentId: currentId,
              unread: unread,
              name: _displayName(auth, langProv),
              company: auth.companyName,
              logoutLabel: langProv.t('logout'),
              debugLogLabel: langProv.t('request_log'),
              // العنصر ده بيظهر في debug builds بس؛ في release الوصول بالضغط المطول على اللوجو.
              // أدوات الديبج بتظهر لما AppConfig.showDebugTools = true (مش مربوطة بالـ debug build
              // عشان تشتغل في الـ APK اللي بيتثبّت على الموبايل).
              onDebugLog: AppConfig.showDebugTools ? _openDebugLog : null,
              onSelect: _select,
              onLogout: () {
                Navigator.of(context).pop();
                AccountScreen.confirmLogout(context, auth, langProv);
              },
            ),
            body: Column(
              children: [
                _AppHeader(
                  title: current.label.isEmpty ? langProv.t('driver_portal') : current.label,
                  unread: unread,
                  onMenu: () => _scaffoldKey.currentState?.openDrawer(),
                  onRefresh: () => _refresh(current),
                ),
                Expanded(
                  child: IndexedStack(
                    index: tabs.indexWhere((t) => t.id == currentId),
                    children: [for (final t in tabs) _buildTab(t, auth, currentId)],
                  ),
                ),
                AppBottomMenu(currentId: currentId, unread: unread, onSelect: _select, items: tabs),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _displayName(AuthProvider auth, LanguageProvider langProv) {
    final u = auth.userData ?? {};
    final d = auth.driverData ?? {};
    final n = (u['name'] ?? d['name'] ?? '').toString().trim();
    return n.isNotEmpty ? n : langProv.t('unknown_user');
  }
}

// ───────────────────────── الهيدر (Native) ─────────────────────────
class _AppHeader extends StatelessWidget {
  final String title;
  final int unread;
  final VoidCallback onMenu;
  final VoidCallback onRefresh;
  const _AppHeader({required this.title, required this.unread, required this.onMenu, required this.onRefresh});

  Widget _btn(IconData icon, VoidCallback onTap, {int badge = 0}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppTheme.darkBg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: SizedBox(width: 44, height: 44, child: Icon(icon, color: AppTheme.primaryColor, size: 22)),
          ),
        ),
        if (badge > 0)
          PositionedDirectional(
            top: -4,
            end: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white, width: 2)),
              child: Text(badge > 99 ? '99+' : '$badge', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700, height: 1.1)),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppTheme.dividerColor))),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, end: 12),
            child: Row(
              children: [
                _btn(Icons.menu_rounded, onMenu, badge: unread),
                const SizedBox(width: 12),
                // ضغط مطوّل ٣ ثواني على اللوجو = ديبج مود (لما AppConfig.showDebugTools = true).
                AppConfig.showDebugTools ? HoldToOpenLog(
                  child: Image.asset('assets/vantzia_logo_on_light.png', height: 26, fit: BoxFit.contain),
                ) : Image.asset('assets/vantzia_logo_on_light.png', height: 26, fit: BoxFit.contain),
                const SizedBox(width: 10),
                Container(width: 1, height: 22, color: const Color(0xFFDCDFEB)),
                const SizedBox(width: 10),
                Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF4A4F68)))),
                _btn(Icons.refresh_rounded, onRefresh),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

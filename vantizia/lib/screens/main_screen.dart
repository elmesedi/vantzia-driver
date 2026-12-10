import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/language_provider.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';
import 'webview_screen.dart';
import 'notifications_screen.dart';
import 'account_screen.dart';
import 'login_screen.dart';

/// الهيكل Native: هيدر (قائمة + لوجو + تحديث) + Side Menu (Drawer).
/// المحتوى بين الاتنين = WebView لكل تاب (أو شاشة Native حسب AppConfig.nativeTabs).
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  AppTab _current = AppTab.home;
  final Set<AppTab> _visited = {AppTab.home}; // الـ WebView بيتحمّل أول ما التاب يتفتح
  final Map<AppTab, GlobalKey<WebTabState>> _webKeys = {
    for (final t in AppTab.values) t: GlobalKey<WebTabState>(),
  };
  StreamSubscription<RemoteMessage>? _fcmSub;
  StreamSubscription<String>? _tokenSub;
  String? _lastLang;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupNotificationHandling();
  }

  // لما التطبيق يرجع للمقدمة: نتأكد إن التوكن لسه شغال (24 ساعة)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkSession();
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
      if (isTrip) _webKeys[AppTab.trips]?.currentState?.reload(); // حدّث صفحة رحلاتي
      provider.addNotification(
        title: message.notification?.title ?? langProv.t('new_update'),
        body: message.notification?.body ?? langProv.t('check_notifications'),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message.notification?.title ?? langProv.t('new_update'),
            textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(color: AppTheme.textPrimary)),
        backgroundColor: AppTheme.cardBg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.primaryColor)),
        action: SnackBarAction(label: langProv.t('view'), textColor: AppTheme.primaryColor, onPressed: () => _select(isTrip ? AppTab.trips : AppTab.notifications)),
      ));
    });
  }

  void _select(AppTab tab) {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) Navigator.of(context).pop(); // اقفل الـ side menu
    setState(() {
      _current = tab;
      _visited.add(tab);
    });
  }

  Future<void> _refresh() async {
    if (AppConfig.isNative(_current)) {
      await Provider.of<AuthProvider>(context, listen: false).fetchMe();
    } else {
      await _webKeys[_current]?.currentState?.reload();
    }
  }

  Future<bool> _onBack() async {
    if (!AppConfig.isNative(_current)) {
      final wentBack = await _webKeys[_current]?.currentState?.goBackIfPossible() ?? false;
      if (wentBack) return false;
    }
    if (_current != AppTab.home) {
      _select(AppTab.home);
      return false;
    }
    return true;
  }

  Widget _buildTab(AppTab tab, AuthProvider auth) {
    if (!_visited.contains(tab)) return const SizedBox.shrink();
    if (AppConfig.isNative(tab)) {
      switch (tab) {
        case AppTab.account:
          return AccountScreen(onGoHome: () => _select(AppTab.home));
        case AppTab.notifications:
          return const NotificationsScreen();
        default:
          break;
      }
    }
    return WebTab(key: _webKeys[tab], url: auth.urlFor(tab));
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final langProv = Provider.of<LanguageProvider>(context);
    final unread = context.watch<NotificationProvider>().unreadCount;

    final labels = {
      AppTab.home: langProv.t('home'),
      AppTab.trips: langProv.t('my_trips'),
      AppTab.quickBook: langProv.t('quick_book'),
      AppTab.notifications: langProv.t('notifications'),
      AppTab.account: langProv.t('my_account'),
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark),
      child: WillPopScope(
        onWillPop: () async {
          if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
            Navigator.of(context).pop();
            return false;
          }
          return _onBack();
        },
        child: Directionality(
          textDirection: langProv.isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: AppTheme.darkBg,
            resizeToAvoidBottomInset: false,
            drawer: _SideMenu(
              current: _current,
              unread: unread,
              labels: labels,
              name: _displayName(auth, langProv),
              company: auth.companyName,
              logoutLabel: langProv.t('logout'),
              onSelect: _select,
              onLogout: () {
                Navigator.of(context).pop();
                AccountScreen.confirmLogout(context, auth, langProv);
              },
            ),
            body: Column(
              children: [
                _AppHeader(
                  title: labels[_current] ?? langProv.t('driver_portal'),
                  unread: unread,
                  onMenu: () => _scaffoldKey.currentState?.openDrawer(),
                  onRefresh: _refresh,
                ),
                Expanded(
                  child: IndexedStack(
                    index: AppTab.values.indexOf(_current),
                    children: [for (final t in AppTab.values) _buildTab(t, auth)],
                  ),
                ),
                _BottomMenu(current: _current, unread: unread, onSelect: _select, labels: labels),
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
                Image.asset('assets/vantzia_logo.png', height: 38, fit: BoxFit.contain),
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

// ───────────────────────── الـ Side Menu (Native) ─────────────────────────
class _SideMenu extends StatelessWidget {
  final AppTab current;
  final int unread;
  final Map<AppTab, String> labels;
  final String name;
  final String? company;
  final String logoutLabel;
  final ValueChanged<AppTab> onSelect;
  final VoidCallback onLogout;
  const _SideMenu({
    required this.current,
    required this.unread,
    required this.labels,
    required this.name,
    required this.company,
    required this.logoutLabel,
    required this.onSelect,
    required this.onLogout,
  });

  static const _icons = {
    AppTab.home: Icons.home_rounded,
    AppTab.trips: Icons.calendar_month_rounded,
    AppTab.quickBook: Icons.add_circle_rounded,
    AppTab.notifications: Icons.notifications_rounded,
    AppTab.account: Icons.person_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 300,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(),
      child: Column(
        children: [
          // ───── Header ─────
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 22, 20, 22),
            decoration: const BoxDecoration(color: AppTheme.primaryColor, borderRadius: BorderRadiusDirectional.only(bottomEnd: Radius.circular(28))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 18, offset: const Offset(0, 6))]),
                  child: Image.asset('assets/vantzia_logo.png', height: 72, fit: BoxFit.contain),
                ),
                const SizedBox(height: 16),
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                if (company != null && company!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(company!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFCDD2F0), fontSize: 13.5)),
                ],
              ],
            ),
          ),
          // ───── Items (كل واحد بيفتح URL) ─────
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
              children: [
                for (final tab in AppTab.values)
                  _MenuItem(
                    icon: _icons[tab]!,
                    label: labels[tab]!,
                    selected: current == tab,
                    highlight: tab == AppTab.quickBook,
                    badge: tab == AppTab.notifications ? unread : 0,
                    onTap: () => onSelect(tab),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.dividerColor),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: _MenuItem(icon: Icons.logout_rounded, label: logoutLabel, selected: false, danger: true, onTap: onLogout),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool highlight; // زرار الحجز السريع (برتقالي)
  final bool danger;
  final int badge;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.label, required this.selected, required this.onTap, this.highlight = false, this.danger = false, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    final Color fg = danger
        ? AppTheme.errorColor
        : highlight
            ? const Color(0xFFC2410C)
            : selected
                ? AppTheme.primaryColor
                : AppTheme.textPrimary;
    final Color iconBg = danger
        ? AppTheme.errorSoft
        : highlight
            ? AppTheme.accent
            : selected
                ? Colors.white
                : AppTheme.primarySoft;
    final Color iconFg = highlight ? Colors.white : (danger ? AppTheme.errorColor : AppTheme.primaryColor);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: selected ? AppTheme.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(width: 40, height: 40, decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconFg, size: 22)),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: TextStyle(fontSize: 15.5, fontWeight: selected || highlight ? FontWeight.w700 : FontWeight.w600, color: fg))),
                if (badge > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(999)),
                    child: Text(badge > 99 ? '99+' : '$badge', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── المنيو السفلي (Native) ─────────────────────────
class _BottomMenu extends StatelessWidget {
  final AppTab current;
  final int unread;
  final ValueChanged<AppTab> onSelect;
  final Map<AppTab, String> labels;
  const _BottomMenu({required this.current, required this.unread, required this.onSelect, required this.labels});

  static const _icons = {
    AppTab.home: [Icons.home_outlined, Icons.home_rounded],
    AppTab.trips: [Icons.calendar_month_outlined, Icons.calendar_month_rounded],
    AppTab.quickBook: [Icons.add_rounded, Icons.add_rounded],
    AppTab.notifications: [Icons.notifications_none_rounded, Icons.notifications_rounded],
    AppTab.account: [Icons.person_outline_rounded, Icons.person_rounded],
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppTheme.dividerColor)),
        boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.06), blurRadius: 18, offset: const Offset(0, -6))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final tab in AppTab.values)
                Expanded(
                  child: tab == AppTab.quickBook
                      ? _FabItem(label: labels[tab]!, onTap: () => onSelect(tab))
                      : _NavItem(
                          label: labels[tab]!,
                          icon: _icons[tab]![current == tab ? 1 : 0],
                          selected: current == tab,
                          badge: tab == AppTab.notifications ? unread : 0,
                          onTap: () => onSelect(tab),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final int badge;
  final VoidCallback onTap;
  const _NavItem({required this.label, required this.icon, required this.selected, required this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.primaryColor : AppTheme.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 52,
                  height: 30,
                  decoration: BoxDecoration(color: selected ? AppTheme.primarySoft : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                  child: Icon(icon, size: 22, color: color),
                ),
                if (badge > 0)
                  PositionedDirectional(
                    top: -4,
                    start: 4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white, width: 2)),
                      child: Text(badge > 99 ? '99+' : '$badge', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700, height: 1.1)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: color)),
          ],
        ),
      ),
    );
  }
}

class _FabItem extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _FabItem({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 36,
              child: OverflowBox(
                maxHeight: 64,
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.accent,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6))],
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFC2410C))),
          ],
        ),
      ),
    );
  }
}

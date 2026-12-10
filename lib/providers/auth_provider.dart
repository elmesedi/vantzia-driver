import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/menu_item.dart';
import '../services/api_service.dart';
import '../services/menu_parser.dart';
import '../utils/app_config.dart';
import '../utils/web_host.dart';
import '../services/debug_log.dart';

class AuthProvider with ChangeNotifier {
  bool _isAuthenticated = false;
  String? _accessToken;
  String? _webviewUrl; // الـ URL الأساسي اللي راجع من الـ API (بيختلف حسب company_code)
  Map<String, String> _tabUrls = {}; // URLs مخصصة لكل تاب (اختياري من الـ API)
  String? _companyCode;
  String? _companyName;
  String? _apiBaseUrl; // api_base_url الخاص بالشركة (راجع من login)
  DateTime? _expiresAt; // انتهاء التوكن (expires_in = 24 ساعة)
  Map<String, dynamic>? _userData;
  Map<String, dynamic>? _driverData;
  Map<String, String> _menuUrls = {}; // روابط الويب من GET /driver/menu (key → url)
  Map<String, String> _menuTitles = {}; // أسماء التابات المترجمة من نفس الـ endpoint
  List<AppMenuItem> _menuItems = []; // ← التابات نفسها (سفلية + side menu) من المنيو
  final ApiService _apiService = ApiService();

  bool get isAuthenticated => _isAuthenticated;
  String? get accessToken => _accessToken;
  String? get webviewUrl => _webviewUrl;
  String? get companyCode => _companyCode;
  String? get companyName => _companyName;
  Map<String, dynamic>? get userData => _userData;
  Map<String, dynamic>? get driverData => _driverData;

  /// عناصر المنيو بالترتيب اللي راجع من السيرفر (أو الفاضي لو لسه مفيش رد).
  /// MainScreen هي اللي بتقرر: لو فاضية → التابات الافتراضية.
  List<AppMenuItem> get menuItems => List.unmodifiable(_menuItems);

  /// أول عنصر بيطابق تاب معروف (مثلاً home) لو موجود في المنيو.
  AppMenuItem? itemFor(AppTab tab) {
    for (final i in _menuItems) {
      if (i.tab == tab) return i;
    }
    return null;
  }

  /// اسم التاب من المنيو (مترجم من السيرفر). لو مش موجود نرجع لترجمة التطبيق.
  String? menuTitle(AppTab tab) {
    final t = _menuTitles[tab.menuKey];
    return (t == null || t.isEmpty) ? null : t;
  }

  bool get _tokenExpired => _expiresAt != null && DateTime.now().isAfter(_expiresAt!);

  // --- تحديث اللغة في webview_url (الويب بياخد lang من الـ query) ---
  Future<void> setWebLang(String lang) async {
    // اللغة جزء من روابط المنيو (url و title)، فبنجيبهم من السيرفر من جديد.
    if (_accessToken != null) await _loadMenu(lang);
    final url = _webviewUrl;
    if (url == null || url.isEmpty) return;
    final u = Uri.parse(url);
    if (!u.queryParameters.containsKey('lang') || u.queryParameters['lang'] == lang) {
      notifyListeners();
      return;
    }
    _webviewUrl = u.replace(queryParameters: {...u.queryParameters, 'lang': lang}).toString();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('webview_url', _webviewUrl!);
    notifyListeners(); // تاب الرئيسية بيعمل reload بالرابط الجديد
  }

  /// GET /api/v1/driver/menu: بيرجّع التابات (key + label + url/route + icon)
  /// بالترتيب اللي السيرفر عايزه، ومترجمة حسب [lang].
  /// الروابط فيها التوكن، فبتتجدّد بعد كل دخول أو تغيير لغة.
  ///
  /// لو الرد فاضي أو مش مفهوم: سايبين اللي عندنا زي ما هو (الكاش أو الافتراضي)،
  /// مش بنمسح المنيو القديم بسبب رد غلط.
  Future<void> _loadMenu(String lang) async {
    final token = _accessToken;
    if (token == null || token.isEmpty) return;
    final r = await _apiService.getMenu(token, lang);

    // متسامح مع ردود مفيهاش status أو بترجّع status = true/"1".
    final status = r['status'];
    final okStatus = status == null || status == 1 || status == true || '$status' == '1';
    if (!okStatus) return;

    final parsed = MenuParser.parse(r, lang: lang);
    if (parsed.isEmpty) return;

    _menuItems = parsed;
    _menuUrls = {
      for (final i in parsed)
        if (i.hasUrl) i.key: i.url!,
    };
    _menuTitles = {
      for (final i in parsed) i.key: i.label,
    };

    final home = itemFor(AppTab.home);
    final homeUrl = home?.url;
    if (homeUrl != null && homeUrl.isNotEmpty) _webviewUrl = absoluteUrl(homeUrl);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('menu_raw', jsonEncode([for (final i in parsed) i.toJson()]));
    await prefs.setString('menu_urls', jsonEncode(_menuUrls));
    await prefs.setString('menu_titles', jsonEncode(_menuTitles));
    if (_webviewUrl != null) await prefs.setString('webview_url', _webviewUrl!);
    notifyListeners();
  }

  /// بيقرأ المنيو المحفوظ من الفتحة السابقة عشان التابات تظهر فوراً
  /// قبل ما GET /driver/menu يرجع.
  void _loadCachedMenu(String? raw) {
    if (raw == null || raw.isEmpty) return;
    try {
      final items = AppMenuItem.listFromJson(jsonDecode(raw));
      if (items.isEmpty) return;
      _menuItems = items;
      _menuUrls = {
        for (final i in items)
          if (i.hasUrl) i.key: i.url!,
      };
      _menuTitles = {
        for (final i in items) i.key: i.label,
      };
    } catch (e) {
      debugPrint('❌ [MENU] cached menu parse error: $e');
    }
  }

  // --- التحقق من الجلسة (بيتنده لما التطبيق يرجع للمقدمة) ---
  // بيرجّع false لو التوكن انتهى → اللي نادى لازم يرجّع السائق لشاشة الدخول.
  Future<bool> validateSession() async {
    if (!_isAuthenticated || _accessToken == null) return false;
    if (_tokenExpired) {
      await logout();
      return false;
    }
    final me = await _apiService.getMe(_accessToken!);
    if (me['status'] == 1) {
      _userData = me['data']['user'];
      _driverData = me['data']['driver'];
      notifyListeners();
      return true;
    }
    if (me['code'] == 401) {
      await logout();
      return false;
    }
    return true; // خطأ شبكة → نكمّل بالجلسة الحالية
  }

  // --- URL الخاص بكل تاب ---
  // حسب الـ docs: الـ API بيرجّع webview_url بالشكل
  //   https://<host>/driver/webview-auth?token=<access_token>&lang=en
  // ده رابط الدخول للويب (بيسجّل السائق بالتوكن) فبنفتحه في تاب "الرئيسية" الأول.
  // باقي التابات = نفس الدومين + AppConfig.webBasePath + مسار التاب (بنفس الجلسة/الكوكيز).
  // لو الـ API رجّع urls مخصصة لكل تاب بتتستخدم الأول.
  String urlFor(AppTab tab) {
    final fromMenu = _menuUrls[tab.menuKey];
    if (fromMenu != null && fromMenu.isNotEmpty) return absoluteUrl(fromMenu);

    final explicit = _tabUrls[tab.key];
    if (explicit != null && explicit.isNotEmpty) return absoluteUrl(explicit);

    final base = _webviewUrl ?? '';
    if (base.isEmpty) return '';
    if (tab == AppTab.home) return forceWebviewHost(base); // webview-auth

    final path = AppConfig.tabPaths[tab] ?? '';
    final u = Uri.parse(base);
    return forceWebviewHost('${u.scheme}://${u.authority}${AppConfig.webBasePath}$path');
  }

  /// URL التاب لعنصر من المنيو: رابط السيرفر لو موجود، وإلا المسار الافتراضي
  /// للتاب المعروف. بيرجّع '' لو العنصر مالوش رابط ومالوش تاب معروف.
  String urlForItem(AppMenuItem item) {
    final direct = absoluteUrl(item.url);
    if (direct.isNotEmpty) return direct;
    if (item.tab != null) return urlFor(item.tab!);
    return '';
  }

  /// أصل الموقع (scheme + host) اللي بنكمّل بيه المسارات النسبية.
  String get _webOrigin {
    final base = _webviewUrl?.trim() ?? '';
    if (base.isNotEmpty) {
      try {
        final u = Uri.parse(base);
        if (u.hasScheme && u.host.isNotEmpty) return '${u.scheme}://${u.authority}';
      } catch (_) {}
    }
    return ApiService.companyApiBase ?? ApiService.standaloneBaseUrl;
  }

  /// بيحوّل أي رابط راجع من السيرفر لرابط كامل:
  /// `/driver/trips` → `https://<host>/driver/trips`،
  /// `stage.vantzia.com/driver` → `https://stage.vantzia.com/driver`.
  String absoluteUrl(String? raw) => forceWebviewHost(_absoluteUrl(raw));

  String _absoluteUrl(String? raw) {
    final s = raw?.trim() ?? '';
    if (s.isEmpty) return '';
    final lower = s.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) return s;
    if (s.startsWith('//')) return 'https:$s';
    final origin = _webOrigin;
    if (s.startsWith('/')) return '$origin$s';
    final firstSeg = s.split('/').first;
    if (firstSeg.contains('.')) return 'https://$s';
    return '$origin/$s';
  }

  Map<String, String> _parseUrls(dynamic raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
    }
    return {};
  }

  // --- CHECK LOGIN STATUS ---
  Future<void> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    var token = prefs.getString('auth_token');
    // تنظيف: أي جلسة dev قديمة اتخزنت من نسخة تجريبية سابقة تتمسح.
    final savedWeb = prefs.getString('webview_url') ?? '';
    if (token == 'dev-token' || savedWeb.contains('stage.vantzia.com')) {
      await prefs.clear();
      token = null;
    }
    final savedUrl = prefs.getString('webview_url');
    final savedUrls = prefs.getString('tab_urls');
    final savedMenu = prefs.getString('menu_urls');
    final savedTitles = prefs.getString('menu_titles');
    final savedMenuRaw = prefs.getString('menu_raw');
    _companyCode = prefs.getString('company_code');
    _companyName = prefs.getString('company_name');
    _apiBaseUrl = prefs.getString('api_base_url');
    final exp = prefs.getInt('token_expires_at');
    _expiresAt = exp != null ? DateTime.fromMillisecondsSinceEpoch(exp) : null;
    ApiService.setCompanyApiBase(_apiBaseUrl);

    if (token != null) {
      _accessToken = token;
      _webviewUrl = savedUrl;
      _tabUrls = savedUrls != null ? _parseUrls(jsonDecode(savedUrls)) : {};
      _menuUrls = savedMenu != null ? _parseUrls(jsonDecode(savedMenu)) : {};
      _menuTitles = savedTitles != null ? _parseUrls(jsonDecode(savedTitles)) : {};
      _loadCachedMenu(savedMenuRaw); // التابات تظهر قبل ما الريكوست يرجع
      _isAuthenticated = true;

      if (_tokenExpired) { // التوكن (24 ساعة) انتهى → دخول من جديد
        await logout();
        return;
      }

      final meResult = await _apiService.getMe(token);
      if (meResult['status'] == 1) {
        _userData = meResult['data']['user'];
        _driverData = meResult['data']['driver'];
      } else if (meResult['code'] == 401) {
        await logout(); // التوكن انتهى (24 ساعة) → رجوع لشاشة الدخول
        return;
      }
      // أي خطأ تاني (نت ضعيف مثلًا) → نكمّل بالجلسة المحفوظة بدل ما نطلّع السائق
      // روابط المنيو فيها التوكن، فبنجددها كل ما التطبيق يفتح.
      await _loadMenu(prefs.getString('app_lang') ?? 'ar');
    } else {
      _isAuthenticated = false;
    }
    notifyListeners();
  }

  // --- LOGIN ---
  // company_code بيتبعت للـ API، والـ API يرجّع webview_url حسب الكود
  Future<Map<String, dynamic>> login(String email, String password, String lang, String companyCode) async {
    final result = await _apiService.login(email, password, lang, companyCode);
    DebugLog.instance.info(
      'LOGIN نتيجة: status=${result['status']}'
      ' | message=${result['message'] ?? '-'}'
      ' | api_base_url=${result['api_base_url'] ?? '-'}'
      ' | company=${result['company_name'] ?? '-'}',
    );

    if (result['status'] == 1) {
      _isAuthenticated = true;
      _accessToken = result['access_token'];
      _companyCode = companyCode.trim();
      _companyName = result['company_name']?.toString();
      final rawApi = result['api_base_url']?.toString();
      // بكود شركة: نستخدم api_base_url بتاعها. من غير كود: نتجاهله ونفضل على الـ API الأساسي.
      _apiBaseUrl = companyCode.trim().isNotEmpty ? ((rawApi != null && rawApi.isNotEmpty) ? rawApi : ApiService.centralBaseUrl) : null;
      final expiresIn = int.tryParse('${result['expires_in'] ?? ''}');
      _expiresAt = expiresIn != null ? DateTime.now().add(Duration(seconds: expiresIn)) : null;
      ApiService.setCompanyApiBase(_apiBaseUrl); // باقي الطلبات تروح لـ API الشركة
      _tabUrls = _parseUrls(result['urls']); // اختياري
      // webview_url من الـ API (فيه token و lang). لو مرجعش (login متعدد الشركات)
      // بنركّبه بنفس الشكل الموثّق من api_base_url.
      final serverWeb = result['webview_url']?.toString();
      if (serverWeb != null && serverWeb.isNotEmpty) {
        _webviewUrl = forceWebviewHost(serverWeb);
      } else {
        final webHost = ApiService.companyApiBase ?? ApiService.standaloneBaseUrl;
        _webviewUrl = '$webHost${AppConfig.webBasePath}/webview-auth'
            '?token=${Uri.encodeQueryComponent(_accessToken ?? '')}&lang=$lang';
      }
      // اسم السائق من رد الدخول (لحد ما /me يرجع)
      final d = result['driver'];
      if (d is Map) {
        final name = '${d['first_name'] ?? ''} ${d['last_name'] ?? ''}'.trim();
        _userData = {'name': name};
        _driverData = Map<String, dynamic>.from(d);
      }

      await _loadMenu(lang); // التابات وروابط الويب من GET /driver/menu
      DebugLog.instance.info(
        'LOGIN تمام: api_base_url=${_apiBaseUrl ?? '(الـ standalone)'}'
        ' | webview_host=${Uri.tryParse(_webviewUrl ?? '')?.host ?? '-'}'
        ' | منيو=${_menuItems.length} عنصر',
      );
      await _persist(lang);
      notifyListeners();

      return {'success': true, 'webview_url': _webviewUrl};
    } else {
      return {'success': false, 'error_type': result['error_type'] ?? 'server', 'message': result['message'] ?? ''};
    }
  }

  Future<void> _persist(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', _accessToken!);
    await prefs.setString('app_lang', lang);
    if (_companyCode != null) await prefs.setString('company_code', _companyCode!);
    if (_companyName != null) await prefs.setString('company_name', _companyName!);
    if (_apiBaseUrl != null && _apiBaseUrl!.isNotEmpty) {
      await prefs.setString('api_base_url', _apiBaseUrl!);
    } else {
      await prefs.remove('api_base_url'); // دخول بدون كود شركة → الـ API الأساسي
    }
    if (_companyName == null) await prefs.remove('company_name');
    if (_expiresAt != null) await prefs.setInt('token_expires_at', _expiresAt!.millisecondsSinceEpoch);
    if (_webviewUrl != null) await prefs.setString('webview_url', _webviewUrl!);
    await prefs.setString('tab_urls', jsonEncode(_tabUrls));
    await prefs.setString('menu_urls', jsonEncode(_menuUrls));
    await prefs.setString('menu_titles', jsonEncode(_menuTitles));
    await prefs.setString('menu_raw', jsonEncode([for (final i in _menuItems) i.toJson()]));
  }

  // --- FETCH ME ---
  Future<Map<String, dynamic>> fetchMe() async {
    if (_accessToken == null) return {'success': false};

    final result = await _apiService.getMe(_accessToken!);
    if (result['status'] == 1) {
      _userData = result['data']['user'];
      _driverData = result['data']['driver'];
      notifyListeners();
      return {'success': true};
    }
    return {'success': false};
  }

  // --- SEND FCM TOKEN ---
  Future<void> updateFcmToken(String fcmToken) async {
    if (_accessToken != null) {
      await _apiService.updateFCMToken(_accessToken!, fcmToken);
    }
  }

  // --- LOGOUT ---
  Future<void> logout() async {
    // نمسح كوكيز الويب مع الخروج عشان الجلسة الجاية تبدأ نضيفة.
    try { await WebViewCookieManager().clearCookies(); } catch (_) {}
    if (_accessToken != null) {
      await _apiService.logout(_accessToken!);
    }

    _isAuthenticated = false;
    _accessToken = null;
    _webviewUrl = null;
    _apiBaseUrl = null;
    _expiresAt = null;
    _companyName = null;
    ApiService.setCompanyApiBase(null);
    _tabUrls = {};
    _menuUrls = {};
    _menuTitles = {};
    _menuItems = [];
    _userData = null;
    _driverData = null;

    // نحافظ على كود الشركة واللغة عشان يظهروا في شاشة الدخول
    final prefs = await SharedPreferences.getInstance();
    final lastCompany = _companyCode;
    final lang = prefs.getString('app_lang');
    await prefs.clear();
    if (lastCompany != null) await prefs.setString('company_code', lastCompany);
    if (lang != null) await prefs.setString('app_lang', lang);

    notifyListeners();
  }
}

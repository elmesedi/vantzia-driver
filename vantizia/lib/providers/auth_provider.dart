import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../utils/app_config.dart';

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
  final ApiService _apiService = ApiService();

  bool get isAuthenticated => _isAuthenticated;
  String? get accessToken => _accessToken;
  String? get webviewUrl => _webviewUrl;
  String? get companyCode => _companyCode;
  String? get companyName => _companyName;
  Map<String, dynamic>? get userData => _userData;
  Map<String, dynamic>? get driverData => _driverData;

  // TEMP-DEV: هل الجلسة الحالية دخول مؤقت؟
  bool get _isDev => AppConfig.enableDevLogin && _accessToken == AppConfig.devToken; // TEMP-DEV

  bool get _tokenExpired => _expiresAt != null && DateTime.now().isAfter(_expiresAt!);

  // --- تحديث اللغة في webview_url (الويب بياخد lang من الـ query) ---
  Future<void> setWebLang(String lang) async {
    final url = _webviewUrl;
    if (url == null || url.isEmpty) return;
    final u = Uri.parse(url);
    if (!u.queryParameters.containsKey('lang') || u.queryParameters['lang'] == lang) return;
    _webviewUrl = u.replace(queryParameters: {...u.queryParameters, 'lang': lang}).toString();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('webview_url', _webviewUrl!);
    notifyListeners(); // تاب الرئيسية بيعمل reload بالرابط الجديد
  }

  // --- التحقق من الجلسة (بيتنده لما التطبيق يرجع للمقدمة) ---
  // بيرجّع false لو التوكن انتهى → اللي نادى لازم يرجّع السائق لشاشة الدخول.
  Future<bool> validateSession() async {
    if (!_isAuthenticated || _accessToken == null) return false;
    if (_isDev) return true; // TEMP-DEV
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
    final explicit = _tabUrls[tab.key];
    if (explicit != null && explicit.isNotEmpty) return explicit;

    final base = _webviewUrl ?? '';
    if (base.isEmpty) return '';
    if (tab == AppTab.home) return base; // webview-auth

    final path = AppConfig.tabPaths[tab] ?? '';
    final u = Uri.parse(base);
    return '${u.scheme}://${u.authority}${AppConfig.webBasePath}$path';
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
    final token = prefs.getString('auth_token');
    final savedUrl = prefs.getString('webview_url');
    final savedUrls = prefs.getString('tab_urls');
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
      _isAuthenticated = true;

      if (_tokenExpired) { // التوكن (24 ساعة) انتهى → دخول من جديد
        await logout();
        return;
      }

      // TEMP-DEV: الدخول المؤقت مالوش API
      if (_isDev) { // TEMP-DEV
        _setDevUser(); // TEMP-DEV
        notifyListeners(); // TEMP-DEV
        return; // TEMP-DEV
      } // TEMP-DEV

      final meResult = await _apiService.getMe(token);
      if (meResult['status'] == 1) {
        _userData = meResult['data']['user'];
        _driverData = meResult['data']['driver'];
      } else if (meResult['code'] == 401) {
        await logout(); // التوكن انتهى (24 ساعة) → رجوع لشاشة الدخول
        return;
      }
      // أي خطأ تاني (نت ضعيف مثلًا) → نكمّل بالجلسة المحفوظة بدل ما نطلّع السائق
    } else {
      _isAuthenticated = false;
    }
    notifyListeners();
  }

  // --- LOGIN ---
  // company_code بيتبعت للـ API، والـ API يرجّع webview_url حسب الكود
  Future<Map<String, dynamic>> login(String email, String password, String lang, String companyCode) async {
    // TEMP-DEV ───────────── دخول مؤقت بدون API (احذف البلوك ده أو علّقه) ─────────────
    if (AppConfig.enableDevLogin && email == AppConfig.devUser && password == AppConfig.devPass) { // TEMP-DEV
      _isAuthenticated = true; // TEMP-DEV
      _accessToken = AppConfig.devToken; // TEMP-DEV
      _webviewUrl = AppConfig.devWebBase; // TEMP-DEV
      _tabUrls = {}; // TEMP-DEV
      _companyName = 'Vantzia (dev)'; // TEMP-DEV
      _companyCode = companyCode; // TEMP-DEV
      _setDevUser(); // TEMP-DEV
      await _persist(lang); // TEMP-DEV
      notifyListeners(); // TEMP-DEV
      return {'success': true, 'webview_url': _webviewUrl}; // TEMP-DEV
    } // TEMP-DEV
    // TEMP-DEV ───────────────────────────── نهاية الدخول المؤقت ─────────────────────────────

    final result = await _apiService.login(email, password, lang, companyCode);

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
        _webviewUrl = serverWeb;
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

      await _persist(lang);
      notifyListeners();

      return {'success': true, 'webview_url': _webviewUrl};
    } else {
      return {'success': false, 'message': result['message'] ?? 'فشل تسجيل الدخول'};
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
  }

  // TEMP-DEV: بيانات سائق وهمية للدخول المؤقت
  void _setDevUser() { // TEMP-DEV
    _userData = {'name': 'سائق تجريبي', 'email': 'dev@example.com'}; // TEMP-DEV
    _driverData = {'name': 'سائق تجريبي', 'mobile': '0500000000', 'address': '—'}; // TEMP-DEV
  } // TEMP-DEV

  // --- FETCH ME ---
  Future<Map<String, dynamic>> fetchMe() async {
    if (_accessToken == null) return {'success': false};
    if (_isDev) return {'success': true}; // TEMP-DEV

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
    if (_isDev) return; // TEMP-DEV
    if (_accessToken != null) {
      await _apiService.updateFCMToken(_accessToken!, fcmToken);
    }
  }

  // --- LOGOUT ---
  Future<void> logout() async {
    if (_accessToken != null && !_isDev) { // TEMP-DEV (الشرط !_isDev بس)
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

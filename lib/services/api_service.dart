import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../utils/app_config.dart';
import 'debug_log.dart';

/// اختيار الـ API حسب كود الشركة:
///  • من غير company_code → الـ API الأساسي (standalone):
///       POST {base}/api/v1/driver/login   { email, password }
///       وباقي الطلبات (me / logout / fcm-token) على نفس السيرفر.
///  • بـ company_code → السيرفر المركزي (Central):
///       POST {base}/api/driver-app/login { company_code, email, password }
///       والرد فيه api_base_url الخاص بالشركة، وباقي الطلبات بتروح عليه:
///       {api_base_url}/api/v1/driver/...
///       ولو الرابط ده 404 → بيجرّب {base}/api/v1/driver/login بنفس الـ company_code.
///  • كل الطلبات المحمية: Authorization: Bearer <access_token>
class ApiService {
  /// الـ API الأساسي (دخول بدون كود شركة + طلباته).
  /// الافتراضي www.vantzia.com. تغييره من غير كود:
  ///   flutter build apk --dart-define=VANTZIA_API=https://vantzia.com
  static const String standaloneBaseUrl = String.fromEnvironment(
    'VANTZIA_API',
    defaultValue: 'https://www.vantzia.com',
  );

  /// السيرفر المركزي (دخول بكود الشركة: /api/driver-app/login).
  static const String centralBaseUrl = String.fromEnvironment(
    'VANTZIA_CENTRAL',
    defaultValue: 'https://www.vantzia.com',
  );

  /// الـ API الخاص بالشركة (بدون /api في الآخر). بيتضبط بعد الدخول بكود شركة،
  /// ولو null يبقى الجلسة على الـ API الأساسي.
  static String? companyApiBase;

  /// بيشيل أي "/" أو "/api" أو "/api/v1" من آخر الـ api_base_url الراجع من الـ API.
  static String? normalizeBase(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    var s = raw.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.endsWith('/api/v1')) s = s.substring(0, s.length - 7);
    if (s.endsWith('/api')) s = s.substring(0, s.length - 4);
    return s;
  }

  static void setCompanyApiBase(String? raw) => companyApiBase = normalizeBase(raw);

  String get _v1 => '${companyApiBase ?? standaloneBaseUrl}/api/v1';

  Map<String, String> _headers({String? token, String? lang}) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (lang != null) 'Accept-Language': lang,
        if (token != null) 'Authorization': 'Bearer $token',
      };

  /// وقت بداية الطلب الحالي (لحساب زمن الرد في _logRes).
  DateTime? _reqStartedAt;

  void _logReq(String method, Uri uri, Map<String, String> headers, [String? body]) {
    _reqStartedAt = DateTime.now();
    debugPrint("\n================ API REQUEST ================");
    debugPrint("🌐 [API] METHOD: $method");
    debugPrint("🚀 [API] FINAL REQUEST URL: $uri");
    if (body != null) debugPrint("📦 [API] Body: $body");
    debugPrint("=============================================\n");
    // نسخة في سجل الطلبات اللي المستخدم بيشوفه من الموبايل (الباسورد/التوكن مقنّعين).
    DebugLog.instance.request(method: method, url: uri.toString(), body: body);
  }

  void _logRes(http.Response r) {
    final ms = _reqStartedAt == null ? null : DateTime.now().difference(_reqStartedAt!).inMilliseconds;
    debugPrint("✅ [API] Response Code: ${r.statusCode} (${ms ?? '-'}ms)");
    debugPrint("📄 [API] Response Body: ${r.body}");
    DebugLog.instance.response(statusCode: r.statusCode, body: r.body, durationMs: ms);
  }

  /// استثناء (شبكة/JSON/غيره) بيتسجل مع اسم الطلب.
  void _logError(String label, Object e, [StackTrace? st]) {
    debugPrint("❌ [API] $label: $e");
    DebugLog.instance.error(e, label: label, stackTrace: st);
  }

  // --- 1. LOGIN ---
  Future<Map<String, dynamic>> login(String email, String password, String lang, String companyCode) async {
    final code = companyCode.trim();
    final multiTenant = code.isNotEmpty;

    // company_code موجود → /api/driver-app/login على السيرفر المركزي (يرجّع api_base_url)
    //                     ولو الرابط ده مش موجود (404) → /api/v1/driver/login بنفس الهوست.
    // company_code فاضي  → /api/v1/driver/login على الـ standalone.
    final candidates = <Uri>[
      if (multiTenant) ...[
        Uri.parse('$centralBaseUrl/api/driver-app/login'),
        Uri.parse('$centralBaseUrl/api/v1/driver/login'),
      ] else
        Uri.parse('$standaloneBaseUrl/api/v1/driver/login'),
    ];

    final headers = _headers(lang: lang);
    final body = jsonEncode({
      if (multiTenant) 'company_code': code,
      'email': email,
      'password': password,
    });

    // ── سطر واضح في سجل الطلبات: إحنا بندخل على أنهي base وبأنهي طريقة ──
    DebugLog.instance.info(
      'LOGIN: base=${multiTenant ? centralBaseUrl : standaloneBaseUrl}'
      ' | company_code=${multiTenant ? code : '(فاضي)'}'
      ' | companyApiBase=${companyApiBase ?? '(لسه)'}'
      ' | محاولات=${candidates.length}',
    );

    Map<String, dynamic> last = {'status': 0, 'error_type': 'server', 'message': 'login failed'};

    for (final uri in candidates) {
      _logReq('POST', uri, headers, body);
      try {
        final response = await http.post(uri, headers: headers, body: body);
        _logRes(response);
        // أول 500 حرف من رد اللوجين (زي ما هو مطلوب في شاشة الدخول).
        DebugLog.instance.info('LOGIN response[${response.statusCode}] أول $kLoginBodyLimit حرف: '
            '${DebugLog.clip(response.body, kLoginBodyLimit)}');

        Map<String, dynamic> data = {};
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) data = decoded;
        } catch (_) {}

        if (response.statusCode == 200) {
          if (data['status'] == 1 && data['access_token'] != null) return data;
          return {'status': 0, 'error_type': 'server', 'message': (data['message'] ?? '').toString()};
        }

        // التفاصيل الفنية (الرابط/الكود/رد السيرفر) في سجل الطلبات بس.
        // المستخدم بيشوف رسالة واضحة حسب النوع (error_type) بلغته.
        final serverMsg = (data['message'] ?? '').toString();
        final code404Company = response.statusCode == 404 && serverMsg.toLowerCase().contains('company');
        if (code404Company) {
          return {'status': 0, 'error_type': 'company', 'http': 404, 'message': serverMsg};
        }
        if (response.statusCode == 404 || response.statusCode == 405) {
          // الرابط مش موجود على السيرفر → جرّب الرابط اللي بعده
          last = {'status': 0, 'error_type': 'server', 'http': response.statusCode, 'message': 'route ${uri.path} ${response.statusCode}'};
          continue;
        }
        if (response.statusCode == 401 || response.statusCode == 400 || response.statusCode == 403 || response.statusCode == 422) {
          return {'status': 0, 'error_type': 'invalid', 'http': response.statusCode, 'message': serverMsg};
        }
        return {'status': 0, 'error_type': 'server', 'http': response.statusCode, 'message': serverMsg};
      } catch (e) {
        _logError('API', e, StackTrace.current);
        last = {'status': 0, 'error_type': 'network', 'message': 'Connection error: $e'};
      }
    }
    return last;
  }

  // --- 2. GET ME (PROFILE) ---
  Future<Map<String, dynamic>> getMe(String token) async {
    final uri = Uri.parse('$_v1/driver/me');
    final headers = _headers(token: token);
    _logReq('GET', uri, headers);
    try {
      final response = await http.get(uri, headers: headers);
      _logRes(response);
      if (response.statusCode == 200) return jsonDecode(response.body);
      return {'status': 0, 'code': response.statusCode};
    } catch (e) {
      _logError('API', e, StackTrace.current);
      return {'status': 0, 'code': 0, 'message': 'Connection error: $e'};
    }
  }

  // --- 3. SEND FCM TOKEN ---
  Future<Map<String, dynamic>> updateFCMToken(String token, String fcmToken) async {
    final uri = Uri.parse('$_v1/driver/fcm-token');
    final headers = _headers(token: token);
    final body = jsonEncode({'fcm_token': fcmToken});
    _logReq('POST', uri, headers, body);
    try {
      final response = await http.post(uri, headers: headers, body: body);
      _logRes(response);
      if (response.statusCode == 200) return jsonDecode(response.body);
      return {'status': 0};
    } catch (e) {
      _logError('FCM', e, StackTrace.current);
      return {'status': 0};
    }
  }

  // --- 4. LOGOUT ---
  Future<Map<String, dynamic>> logout(String token) async {
    final uri = Uri.parse('$_v1/driver/logout');
    final headers = _headers(token: token);
    _logReq('POST', uri, headers);
    try {
      final response = await http.post(uri, headers: headers);
      _logRes(response);
      if (response.statusCode == 200) return jsonDecode(response.body);
      return {'status': 0};
    } catch (e) {
      _logError('API', e, StackTrace.current);
      return {'status': 0};
    }
  }

  // --- SEND NOTIFICATION (للتجربة فقط) ---
  // POST /api/v1/driver/send-notification  { type: trip_assigned | trip_cancelled, booking_id }
  // ده عادةً بيتنده من السيرفر/لوحة التحكم، مش من تطبيق السائق.
  Future<Map<String, dynamic>> sendNotification(String token, {required String type, required int bookingId}) async {
    final uri = Uri.parse('$_v1/driver/send-notification');
    final headers = _headers(token: token);
    final body = jsonEncode({'type': type, 'booking_id': bookingId});
    _logReq('POST', uri, headers, body);
    try {
      final response = await http.post(uri, headers: headers, body: body);
      _logRes(response);
      if (response.statusCode == 200) return jsonDecode(response.body);
      return {'status': 0, 'code': response.statusCode};
    } catch (e) {
      return {'status': 0};
    }
  }

  // --- 6. MENU (روابط الويب لكل تاب) ---
  // GET {base}/api/v1/driver/menu?lang=ar  →  { status, menu:[{key,title,url}] }
  Future<Map<String, dynamic>> getMenu(String token, String lang) async {
    final uri = Uri.parse('$_v1/driver/menu?lang=$lang');
    final headers = _headers(token: token);
    _logReq('GET', uri, headers);
    try {
      final response = await http.get(uri, headers: headers);
      _logRes(response);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
        return {'status': 0};
      }
      return {'status': 0, 'code': response.statusCode};
    } catch (e) {
      _logError('Menu', e, StackTrace.current);
      return {'status': 0, 'code': 0};
    }
  }

  // --- 5. UPDATE LOCATION ---
  // ملحوظة: الـ endpoint ده مش موجود في Postman collection الجديد؛ سبته زي ما هو (driver/location).
  Future<void> updateDriverLocation({
    required String token,
    required double latitude,
    required double longitude,
    required double speed,
    required double heading,
    required double accuracy,
  }) async {
    if (!AppConfig.sendLocation) return; // الـ endpoint مش في الـ docs
    final uri = Uri.parse('$_v1/driver/location');
    final headers = _headers(token: token);
    final body = jsonEncode({'lat': latitude, 'lng': longitude, 'speed': speed, 'heading': heading});
    _logReq('POST', uri, headers, body);
    try {
      final response = await http.post(uri, headers: headers, body: body);
      _logRes(response);
    } catch (e) {
      _logError('Location', e, StackTrace.current);
    }
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../utils/app_config.dart';

/// اختيار الـ API حسب كود الشركة:
///  • من غير company_code → الـ API الأساسي (standalone):
///       POST https://demo.vantzia.com/api/v1/driver/login   { email, password }
///       وباقي الطلبات (me / logout / fcm-token) على نفس السيرفر.
///  • بـ company_code → السيرفر المركزي (Central):
///       POST https://stage.vantzia.com/api/driver-app/login { company_code, email, password }
///       والرد فيه api_base_url الخاص بالشركة، وباقي الطلبات بتروح عليه:
///       {api_base_url}/api/v1/driver/...   (Bearer access_token)
class ApiService {
  /// الـ API الأساسي (دخول بدون كود شركة + طلباته).
  static const String standaloneBaseUrl = 'https://demo.vantzia.com';

  /// السيرفر المركزي (دخول بكود الشركة فقط).
  static const String centralBaseUrl = 'https://stage.vantzia.com';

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

  void _logReq(String method, Uri uri, Map<String, String> headers, [String? body]) {
    debugPrint("\n================ API REQUEST ================");
    debugPrint("🌐 [API] METHOD: $method");
    debugPrint("🚀 [API] FINAL REQUEST URL: $uri");
    if (body != null) debugPrint("📦 [API] Body: $body");
    debugPrint("=============================================\n");
  }

  void _logRes(http.Response r) {
    debugPrint("✅ [API] Response Code: ${r.statusCode}");
    debugPrint("📄 [API] Response Body: ${r.body}");
  }

  // --- 1. LOGIN (Central) ---
  Future<Map<String, dynamic>> login(String email, String password, String lang, String companyCode) async {
    // company_code موجود → Central (stage) : /api/driver-app/login
    // company_code فاضي  → الـ API الأساسي (demo): /api/v1/driver/login
    final multiTenant = companyCode.trim().isNotEmpty;
    final uri = Uri.parse(multiTenant ? '$centralBaseUrl/api/driver-app/login' : '$standaloneBaseUrl/api/v1/driver/login');
    final headers = _headers(lang: lang);
    final body = jsonEncode({
      if (multiTenant) 'company_code': companyCode.trim(),
      'email': email,
      'password': password,
    });
    _logReq('POST', uri, headers, body);

    try {
      final response = await http.post(uri, headers: headers, body: body);
      _logRes(response);

      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}

      if (response.statusCode == 200) {
        if (data['status'] == 1 && data['access_token'] != null) return data;
        return {'status': 0, 'message': (data['message'] ?? 'رد غير متوقع من السيرفر').toString()};
      }
      // رسالة السيرفر + كود الـ HTTP (يساعد في معرفة سبب الفشل)
      String msg = (data['message'] ?? 'بيانات الدخول غير صحيحة').toString();
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        msg = first is List && first.isNotEmpty ? first.first.toString() : msg;
      }
      if (response.statusCode == 404) {
        // 404 = الرابط مش موجود على السيرفر. بنعرض الرابط عشان نعرف المشكلة فين.
        final hint = multiTenant ? '' : ' — الدخول بدون كود شركة غير متاح هنا، أدخل كود الشركة';
        return {'status': 0, 'message': 'الرابط غير موجود (404): ${uri.path}$hint'};
      }
      return {'status': 0, 'message': '$msg (${response.statusCode})'};
    } catch (e) {
      debugPrint("❌ [API] Error: $e");
      return {'status': 0, 'message': 'Connection error: $e'};
    }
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
      debugPrint("❌ [API] Error: $e");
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
      debugPrint("❌ [API] FCM Error: $e");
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
      debugPrint("❌ [API] Error: $e");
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
      debugPrint("❌ [API] Location Error: $e");
    }
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'log_file_sink_stub.dart' if (dart.library.io) 'log_file_sink_io.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// سجل الطلبات (Debug Log) — ده اللي شاشة "ديبج مود" بتقرأ منه.
///
/// • كل request: الوقت + method + الـ URL الكامل + الجسم (مخفي فيه الباسورد/التوكن).
/// • كل response: status code + زمن الرد بالمللي + أول 2000 حرف من الجسم.
///   مع `--dart-define=LOG_LEVEL=verbose` الجسم بيتسجل كامل.
/// • كل حاجة بتحصل في الـ WebView (فتح رابط / كود الرد / نص الصفحة) بتتسجل كـ `web`.
/// • أي exception: الرسالة + أول سطور من الـ stack.
/// • آخر 500 سطر في الذاكرة + نسخة في <documents>/debug_log.txt
///   (عشان اللوج يبقى موجود لو التطبيق قفل فجأة).
///
/// الحقول الحساسة (بما فيها التوكن اللي في الـ URL) بتتقنّع قبل الحفظ والتصدير.
/// ─────────────────────────────────────────────────────────────────────────────

/// مستوى التسجيل من الـ build: `--dart-define=LOG_LEVEL=verbose`
const String kLogLevel = String.fromEnvironment('LOG_LEVEL', defaultValue: 'normal');

/// هل نسجل الجسم كامل؟
bool get isVerboseLog => kLogLevel.toLowerCase() == 'verbose';

/// حد الجسم المسجّل في الوضع العادي.
const int kBodyLimit = 2000;

/// حد الجسم في سطر نتيجة الدخول.
const int kLoginBodyLimit = 500;

/// أقصى عدد سطور محفوظة في الذاكرة.
const int kMaxLogEntries = 500;

/// أقصى حجم لملف اللوج قبل ما يتقص.
const int kMaxLogFileBytes = 512 * 1024;

/// نوع السطر المسجّل (بيتحكم في لونه في الشاشة).
enum LogKind { request, response, web, error, info }

class LogEntry {
  final DateTime time;
  final LogKind kind;
  final String text;

  const LogEntry({required this.time, required this.kind, required this.text});

  String get stamp {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}.${time.millisecond.toString().padLeft(3, '0')}';
  }

  /// السطر كامل زي ما بيظهر في النص الواحد وفي النسخ.
  String get fullLine => '$stamp  $text';
}

class DebugLog extends ChangeNotifier {
  DebugLog._();

  /// النسخة الوحيدة اللي التطبيق كله بيسجل فيها.
  static final DebugLog instance = DebugLog._();

  /// يتقفل في الاختبارات وفي المعاينة (path_provider مش شغال هناك).
  static bool fileLoggingEnabled = true;

  final LogFileSink _sink = const LogFileSink();
  final List<LogEntry> _entries = <LogEntry>[];
  final List<String> _pending = <String>[];
  Timer? _flushTimer;
  String? _filePath;

  List<LogEntry> get entries => List<LogEntry>.unmodifiable(_entries);
  int get count => _entries.length;
  bool get isEmpty => _entries.isEmpty;
  String? get filePath => _filePath;
  bool get verbose => isVerboseLog;
  String get levelLabel => isVerboseLog ? 'verbose' : 'normal';

  /// بيتنده مرة واحدة من main(). لو فشل (مثلاً على منصة مش مدعومة)
  /// التسجيل في الذاكرة بيكمل عادي والملف بس بيتقفل.
  Future<void> init() async {
    if (!fileLoggingEnabled) return;
    try {
      _filePath = await _sink.start(
        '===== Vantzia Driver · ${DateTime.now().toIso8601String()} · $levelLabel =====\n',
      );
    } catch (e) {
      _filePath = null;
      debugPrint('DebugLog: file logging off ($e)');
    }
  }

  // ───────────────────────── التسجيل ─────────────────────────

  void request({required String method, required String url, String? body, String? note}) {
    final b = StringBuffer('[REQ] $method ${redactUrl(url)}');
    if (note != null && note.isNotEmpty) b.write('  [$note]');
    if (body != null && body.isNotEmpty) b.write('\n   body: ${clipBody(body)}');
    _add(LogKind.request, b.toString());
  }

  void response({required int statusCode, String? body, int? durationMs, String? note}) {
    final b = StringBuffer('[RES] $statusCode');
    if (durationMs != null) b.write(' (${durationMs}ms)');
    if (note != null && note.isNotEmpty) b.write('  [$note]');
    if (body != null && body.isNotEmpty) b.write('\n   body: ${clipBody(body)}');
    _add(LogKind.response, b.toString());
  }

  /// أي حاجة بتحصل جوه الـ WebView: فتح رابط، كود الرد، نص الصفحة، خطأ تحميل.
  void web(String message) => _add(LogKind.web, '[WEB] ${redactUrl(message)}');

  void error(Object e, {String? label, StackTrace? stackTrace}) {
    final b = StringBuffer('[ERR] ${label ?? 'error'}: $e');
    final st = stackTrace?.toString().trim();
    if (st != null && st.isNotEmpty) {
      final lines = st.split('\n').take(3).join('\n     ');
      b.write('\n     $lines');
    }
    _add(LogKind.error, b.toString());
  }

  void info(String message) => _add(LogKind.info, '[INFO] ${redactUrl(message)}');

  // ───────────────────────── أدوات ─────────────────────────

  /// أول [limit] حرف من نص بعد تقنيع الأسرار.
  static String clip(String text, int limit) {
    final s = redact(text);
    if (s.length <= limit) return s;
    return '${s.substring(0, limit)}… [+${s.length - limit} حرف]';
  }

  /// الجسم زي ما هو في الوضع العادي، وكامل في verbose.
  static String clipBody(String body) {
    final s = redact(body);
    if (isVerboseLog) return s;
    if (s.length <= kBodyLimit) return s;
    return '${s.substring(0, kBodyLimit)}… [+${s.length - kBodyLimit} حرف]';
  }

  static const Set<String> _sensitiveKeys = <String>{
    'access_token',
    'refresh_token',
    'token',
    'fcm_token',
    'password',
    'passwd',
    'pwd',
    'secret',
    'api_key',
    'authorization',
    'id_token',
  };

  static final RegExp _secretRe = RegExp(
    r'("(?:access_token|refresh_token|token|fcm_token|password|passwd|pwd|secret|api_key|authorization|id_token)"\s*:\s*)("(?:\\.|[^"\\])*"|true|false|null|-?\d+(?:\.\d+)?|[^,\s}\]]+)',
    caseSensitive: false,
  );
  static final RegExp _bearerRe = RegExp(r'Bearer\s+[A-Za-z0-9._\-]+', caseSensitive: false);

  /// توكن/مفتاح جوه الـ URL (?token=...&lang=ar) — لازم يتقنّع كمان،
  /// لأن روابط webview-auth فيها access_token في الـ query.
  static final RegExp _urlSecretRe = RegExp(
    r'([?&](?:token|access_token|refresh_token|id_token|api_key|apikey|key|secret|password|code|session|sessionid|sid|auth|sig|signature)=)([^&#\s]+)',
    caseSensitive: false,
  );

  /// تقنيع التوكن/المفاتيح اللي جوه أي نص فيه روابط (زي سطور الـ WebView).
  static String redactUrl(String text) {
    var s = text.replaceAllMapped(_urlSecretRe, (m) => '${m[1]}***');
    s = s.replaceAllMapped(_bearerRe, (_) => 'Bearer ***');
    return s;
  }

  /// Redacts sensitive JSON properties at any depth, including JSON encoded
  /// inside string values. Non-JSON text gets a conservative key/value pass.
  static String redact(String text) {
    try {
      return jsonEncode(_redactValue(jsonDecode(text)));
    } on FormatException {
      return _redactUnstructured(text);
    }
  }

  static dynamic _redactValue(dynamic value) {
    if (value is Map) {
      return value.map((key, item) {
        final isSensitive = key is String && _sensitiveKeys.contains(key.toLowerCase());
        return MapEntry(key, isSensitive ? '***' : _redactValue(item));
      });
    }
    if (value is List) return value.map(_redactValue).toList(growable: false);
    if (value is String) {
      // JSON may itself be carried as a string in an API response.
      try {
        final nested = jsonDecode(value);
        if (nested is Map || nested is List) return jsonEncode(_redactValue(nested));
      } on FormatException {
        // Treat ordinary strings as text below.
      }
      return _redactUnstructured(value);
    }
    return value;
  }

  static String _redactUnstructured(String text) {
    var s = text.replaceAllMapped(_secretRe, (m) => '${m[1]}"***"');
    s = s.replaceAllMapped(_bearerRe, (_) => 'Bearer ***');
    s = s.replaceAllMapped(_urlSecretRe, (m) => '${m[1]}***');
    return s;
  }

  // ───────────────────────── الإدارة ─────────────────────────

  void clear() {
    _entries.clear();
    _pending.add('===== log cleared · ${DateTime.now().toIso8601String()} =====');
    _scheduleFlush();
    notifyListeners();
  }

  /// نص جاهز للنسخ/المشاركة (بالترتيب الزمني).
  String exportText({bool Function(LogEntry entry)? where}) {
    final b = StringBuffer()
      ..writeln('===== Vantzia Driver · سجل الطلبات =====')
      ..writeln('وقت النسخ: ${DateTime.now().toIso8601String()}')
      ..writeln('المستوى: $levelLabel · عدد السطور: ${_entries.length} · النظام: ${defaultTargetPlatform.name}')
      ..writeln('-----------------------------------------');
    for (final e in _entries) {
      if (where != null && !where(e)) continue;
      b.writeln(e.fullLine);
    }
    return b.toString();
  }

  /// محتوى ملف اللوج (لو موجود).
  Future<String?> readFile() async {
    final path = _filePath;
    if (path == null) return null;
    return _sink.read(path);
  }

  void _add(LogKind kind, String body) {
    final now = DateTime.now();
    final entry = LogEntry(time: now, kind: kind, text: body);
    _entries.add(entry);
    while (_entries.length > kMaxLogEntries) {
      _entries.removeAt(0);
    }
    _pending.add(entry.fullLine);
    _scheduleFlush();
    notifyListeners();
  }

  void _scheduleFlush() {
    if (!fileLoggingEnabled || _filePath == null) return;
    _flushTimer?.cancel();
    _flushTimer = Timer(const Duration(milliseconds: 200), _flush);
  }

  Future<void> _flush() async {
    final path = _filePath;
    if (path == null || _pending.isEmpty) return;
    final chunk = '${_pending.join('\n')}\n';
    _pending.clear();
    try {
      final len = await _sink.size(path);
      if (len > kMaxLogFileBytes) {
        // الملف كبر: نعيد كتابته بآخر 500 سطر بس.
        await _sink.rewrite(path, '===== rotated ${DateTime.now().toIso8601String()} =====\n${exportText()}\n');
      } else {
        await _sink.append(path, chunk);
      }
    } catch (e) {
      debugPrint('DebugLog: flush failed ($e)');
    }
  }
}

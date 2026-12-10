/// نسخة "بدون ملفات": بتتستخدم على الويب وأي منصة مفيهاش `dart:io`.
///
/// الشكل هنا لازم يفضل مطابق لـ `log_file_sink_io.dart` بالحرف،
/// لأن `debug_log.dart` بيختار واحد منهم وقت الـ compile.
class LogFileSink {
  const LogFileSink();

  /// بيفتح/بيعيد كتابة الملف ويرجّع مساره، أو null لو مفيش ملفات.
  Future<String?> start(String header) async => null;

  Future<int> size(String path) async => 0;

  Future<void> append(String path, String chunk) async {}

  Future<void> rewrite(String path, String content) async {}

  Future<String?> read(String path) async => null;
}

import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// نسخة الموبايل/الديسكتوب: ملف `debug_log.txt` في مجلد المستندات.
///
/// الشكل هنا لازم يفضل مطابق لـ `log_file_sink_stub.dart` بالحرف.
class LogFileSink {
  const LogFileSink();

  Future<String?> start(String header) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}${Platform.pathSeparator}debug_log.txt';
    final f = File(path);
    if (!await f.exists()) await f.create(recursive: true);
    // نبدأ بملف جديد عشان أي لوج قديم قبل التقنيع ميفضلش مكشوف.
    await f.writeAsString(header, mode: FileMode.write);
    return path;
  }

  Future<int> size(String path) async {
    try {
      final f = File(path);
      return await f.exists() ? await f.length() : 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> append(String path, String chunk) async {
    await File(path).writeAsString(chunk, mode: FileMode.append);
  }

  Future<void> rewrite(String path, String content) async {
    await File(path).writeAsString(content, mode: FileMode.write);
  }

  Future<String?> read(String path) async {
    try {
      final f = File(path);
      if (!await f.exists()) return null;
      return await f.readAsString();
    } catch (_) {
      return null;
    }
  }
}

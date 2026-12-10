import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:driver/screens/debug_log_screen.dart';
import 'package:driver/services/debug_log.dart';

void main() {
  setUp(() {
    DebugLog.fileLoggingEnabled = false;
    DebugLog.instance.clear();
  });

  test('التوكن اللي جوه الـ URL بيتقنّع', () {
    final url = 'https://www.vantzia.com/driver/webview-auth?token=SUPERSECRET&lang=ar';
    final out = DebugLog.redactUrl(url);
    expect(out.contains('SUPERSECRET'), isFalse);
    expect(out.contains('token=***'), isTrue);
    expect(out.contains('lang=ar'), isTrue);
  });

  test('الباسورد والتوكن في الـ JSON بيتقنّعوا', () {
    final body = '{"email":"a@b.com","password":"123456","access_token":"abc.def"}';
    final out = DebugLog.redact(body);
    expect(out.contains('123456'), isFalse);
    expect(out.contains('abc.def'), isFalse);
    expect(out.contains('a@b.com'), isTrue);
  });

  test('السجل بيسجل الطلبات والردود والويب والأخطاء', () {
    final log = DebugLog.instance;
    log.request(method: 'POST', url: 'https://www.vantzia.com/api/v1/driver/login', body: '{"password":"x"}');
    log.response(statusCode: 403, body: '{"message":"no"}', durationMs: 12);
    log.web('open https://www.vantzia.com/driver/webview-auth?token=SECRET');
    log.error('boom', label: 'API');

    expect(log.count, 4);
    final text = log.exportText();
    expect(text.contains('[REQ] POST'), isTrue);
    expect(text.contains('[RES] 403'), isTrue);
    expect(text.contains('[WEB] open'), isTrue);
    expect(text.contains('[ERR] API: boom'), isTrue);
    expect(text.contains('SECRET'), isFalse); // التوكن اتقنّع
  });

  testWidgets('شاشة الديبج بتعرض السطور وبتفلتر وبتتحول لنص واحد', (tester) async {
    final log = DebugLog.instance;
    log.request(method: 'GET', url: 'https://www.vantzia.com/api/v1/driver/menu?lang=ar');
    log.response(statusCode: 200, body: '{"status":1}', durationMs: 90);

    await tester.pumpWidget(const MaterialApp(home: DebugLogScreen()));
    await tester.pumpAndSettle();

    expect(find.text('ديبج مود'), findsOneWidget);
    expect(find.textContaining('REQ'), findsWidgets);

    // فلتر "أخطاء" وفيه صفر → حالة فاضية
    await tester.tap(find.text('أخطاء 0'));
    await tester.pumpAndSettle();
    expect(find.text('مفيش سطور مطابقة للفلتر'), findsOneWidget);

    // رجوع للكل
    await tester.tap(find.text('الكل 2'));
    await tester.pumpAndSettle();

    // وضع "نص واحد": تيكست فيلد فيه اللوج
    await tester.tap(find.text('نص واحد'));
    await tester.pumpAndSettle();
    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields.length, 2); // البحث + النص
    final textField = fields.firstWhere((f) => f.controller?.text.contains('[REQ] GET') ?? false);
    expect(textField.readOnly, isTrue);
  });
}

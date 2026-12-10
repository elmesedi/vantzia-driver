import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:driver/screens/debug_log_screen.dart';
import 'package:driver/services/debug_log.dart';

void main() {
  setUp(() {
    // الاختبارات ملهاش علاقة بملف اللوج على الجهاز
    DebugLog.fileLoggingEnabled = false;
    DebugLog.instance.clear();
  });

  group('سجل الطلبات (DebugLog)', () {
    test('بيحتفظ بآخر 500 سطر بس وبيشيل الأقدم', () {
      for (var i = 1; i <= 600; i++) {
        DebugLog.instance.info('سطر $i');
      }
      final entries = DebugLog.instance.entries;
      expect(entries.length, kMaxLogEntries);
      expect(entries.first.text, contains('101'));
      expect(entries.last.text, contains('600'));
    });

    test('الجسم بيتقص على 2000 حرف في الوضع العادي', () {
      final body = 'x' * 3000;
      DebugLog.instance.response(statusCode: 200, body: body);
      final text = DebugLog.instance.entries.last.text;
      expect(text, contains('[RES] 200'));
      expect(text, contains('… [+1000'));
      expect(text.contains('x' * 3000), isFalse);
    });

    test('الباسورد والتوكن بيتقنّعوا قبل التسجيل', () {
      DebugLog.instance.request(
        method: 'POST',
        url: 'https://stage.vantzia.com/api/v1/driver/login',
        body: '{"email":"karem.driver@gmail.com","password":"SuperSecret1","access_token":"tok_123"}',
      );
      final text = DebugLog.instance.entries.last.text;
      expect(text, contains('POST https://stage.vantzia.com/api/v1/driver/login'));
      expect(text, contains('"password":"***"'));
      expect(text.contains('SuperSecret1'), isFalse);
      expect(text.contains('tok_123'), isFalse);
      expect(text, contains('karem.driver@gmail.com'));
    });

    test('زمن الرد بيتسجل بالمللي', () {
      DebugLog.instance.request(method: 'GET', url: 'https://x/y');
      DebugLog.instance.response(statusCode: 401, body: '{"status":0}', durationMs: 42);
      expect(DebugLog.instance.entries.last.text, contains('[RES] 401 (42ms)'));
    });

    test('الأخطاء بتتسجل بالرسالة والـ stack', () {
      try {
        throw StateError('boom');
      } catch (e, st) {
        DebugLog.instance.error(e, label: 'API', stackTrace: st);
      }
      final text = DebugLog.instance.entries.last.text;
      expect(text, contains('[ERR] API'));
      expect(text, contains('boom'));
    });

    test('exportText بيرجع السطور بالترتيب الزمني', () {
      DebugLog.instance.info('أول');
      DebugLog.instance.info('تاني');
      final out = DebugLog.instance.exportText();
      expect(out.indexOf('أول') < out.indexOf('تاني'), isTrue);
      expect(out, contains('سجل الطلبات'));
    });

    test('exportText بيقنّع access_token و fcm_token في جسم الرد', () {
      DebugLog.instance.response(
        statusCode: 200,
        body: '{"access_token":"ACCESS_MARKER","fcm_token":"FCM_MARKER"}',
      );
      final out = DebugLog.instance.exportText();
      expect(out, contains('\"access_token\":\"***\"'));
      expect(out, contains('\"fcm_token\":\"***\"'));
      expect(out, isNot(contains('ACCESS_MARKER')));
      expect(out, isNot(contains('FCM_MARKER')));
    });

    test('clear بيفضي القايمة', () {
      DebugLog.instance.info('حاجة');
      expect(DebugLog.instance.count, 1);
      DebugLog.instance.clear();
      expect(DebugLog.instance.count, 0);
    });
  });

  group('شاشة سجل الطلبات', () {
    testWidgets('بتعرض السطور وأزرار نسخ الكل/مسح/مشاركة', (tester) async {
      DebugLog.instance.request(method: 'POST', url: 'https://stage.vantzia.com/api/v1/driver/login');
      DebugLog.instance.response(statusCode: 404, body: '{"message":"not found"}', durationMs: 12);

      await tester.pumpWidget(const MaterialApp(home: DebugLogScreen()));
      await tester.pump();

      expect(find.text('سجل الطلبات'), findsOneWidget);
      expect(find.textContaining('404'), findsWidgets);
      expect(find.text('نسخ الكل'), findsOneWidget);
      expect(find.text('مسح'), findsOneWidget);
      expect(find.text('مشاركة'), findsOneWidget);
      // زرار نسخ لكل سطر
      expect(find.byIcon(Icons.copy_rounded), findsNWidgets(2));
    });

    testWidgets('شاشة موبايل 390×844 مع URL وجسم طويل: مفيش overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      DebugLog.instance.request(
        method: 'POST',
        url: 'https://stage.vantzia.com/api/v1/driver/login?lang=ar&company_code=eltawred&x=${'a' * 200}',
        body: '{"email":"karem.driver@gmail.com","password":"***","long":"${'b' * 400}"}',
      );
      DebugLog.instance.response(
        statusCode: 404,
        durationMs: 187,
        body: '{"status":0,"message":"${'c' * 600}"}',
      );
      DebugLog.instance.info('LOGIN: base=https://stage.vantzia.com | company_code=eltawred');

      await tester.pumpWidget(const MaterialApp(home: DebugLogScreen()));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('نسخ الكل'), findsOneWidget);
    });

    testWidgets('بتقول لو مفيش سطور', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: DebugLogScreen()));
      await tester.pump();
      expect(find.text('مفيش طلبات متسجلة لحد الآن'), findsOneWidget);
    });
  });
}

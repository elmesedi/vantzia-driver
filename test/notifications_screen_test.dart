import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:driver/providers/language_provider.dart';
import 'package:driver/providers/notification_provider.dart';
import 'package:driver/screens/notification_detail_screen.dart';
import 'package:driver/screens/notifications_screen.dart';

NotificationModel _n(String id, String title, {bool read = false, String? url, String? type}) =>
    NotificationModel(
      id: id,
      title: title,
      body: 'نص الإشعار $id',
      timestamp: DateTime.now().subtract(Duration(minutes: int.parse(id.replaceAll(RegExp(r'\D'), '')) * 5 + 1)),
      url: url,
      type: type,
      isRead: read,
    );

Widget _harness(NotificationProvider provider) => MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(value: LanguageProvider()),
        ChangeNotifierProvider<NotificationProvider>.value(value: provider),
      ],
      child: const MaterialApp(home: NotificationsScreen()),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('provider: mark all read / remove / restore / setRead', () {
    final p = NotificationProvider(initial: [_n('1', 'أ'), _n('2', 'ب'), _n('3', 'ج', read: true)], autoLoad: false);
    expect(p.notifications.length, 3);
    expect(p.unreadCount, 2);

    p.markAllAsRead();
    expect(p.unreadCount, 0);

    p.setRead('1', false);
    expect(p.byId('1')!.isRead, false);

    final removed = p.removeById('2');
    expect(removed, isNotNull);
    expect(p.notifications.length, 2);

    p.restore(removed!.item, removed.index);
    expect(p.notifications.length, 3);
    expect(p.byId('2'), isNotNull);

    p.clearAll();
    expect(p.notifications, isEmpty);
  });

  testWidgets('القايمة بتعرض الإشعارات والأدوات', (tester) async {
    final p = NotificationProvider(initial: [_n('1', 'تم إسناد رحلة جديدة'), _n('2', 'تم تحويل مستحقاتك', read: true)], autoLoad: false);
    await tester.pumpWidget(_harness(p));
    await tester.pumpAndSettle();

    expect(find.text('تم إسناد رحلة جديدة'), findsOneWidget);
    expect(find.text('تم تحويل مستحقاتك'), findsOneWidget);
    expect(find.text('تحديد الكل كمقروء'), findsOneWidget);
    expect(find.text('مسح الكل'), findsOneWidget);
    expect(find.text('1 غير مقروء'), findsOneWidget);
  });

  testWidgets('الضغط على إشعار بيفتح صفحة التفاصيل وبيعمله مقروء', (tester) async {
    final p = NotificationProvider(
      initial: [_n('1', 'تم إسناد رحلة جديدة', url: 'https://example.com/trip/1', type: 'trip_assigned')],
      autoLoad: false,
    );
    await tester.pumpWidget(_harness(p));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تم إسناد رحلة جديدة'));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationDetailScreen), findsOneWidget);
    expect(find.text('تفاصيل الإشعار'), findsOneWidget);
    expect(find.text('فتح الرابط'), findsOneWidget); // الإشعار فيه رابط
    expect(p.byId('1')!.isRead, isTrue);
  });

  testWidgets('إشعار من غير رابط بيقول كده بدل زرار ميت', (tester) async {
    final p = NotificationProvider(initial: [_n('1', 'تم تحويل مستحقاتك')], autoLoad: false);
    await tester.pumpWidget(_harness(p));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تم تحويل مستحقاتك'));
    await tester.pumpAndSettle();

    expect(find.text('فتح الرابط'), findsNothing);
    expect(find.textContaining('مفيش معاه رابط'), findsOneWidget);
  });

  testWidgets('مسح الكل بيسأل الأول وبعدين بيفضي الشاشة', (tester) async {
    final p = NotificationProvider(initial: [_n('1', 'إشعار أول')], autoLoad: false);
    await tester.pumpWidget(_harness(p));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مسح الكل'));
    await tester.pumpAndSettle();
    expect(find.text('مسح كل الإشعارات؟'), findsOneWidget);

    // تأكيد
    await tester.tap(find.widgetWithText(TextButton, 'مسح الكل'));
    await tester.pumpAndSettle();

    expect(p.notifications, isEmpty);
    expect(find.text('لا توجد إشعارات'), findsOneWidget);
    // الحالة الفاضية مافيهاش أدوات
    expect(find.text('تحديد الكل كمقروء'), findsNothing);
  });

  testWidgets('السحب للحذف بيحذف ويطلع زرار تراجع', (tester) async {
    final p = NotificationProvider(initial: [_n('1', 'إشعار للسحب'), _n('2', 'إشعار تاني', read: true)], autoLoad: false);
    await tester.pumpWidget(_harness(p));
    await tester.pumpAndSettle();

    // RTL: السحب من نهاية العنصر (الشمال) لنهايته التانية (اليمين) = endToStart
    await tester.drag(find.text('إشعار للسحب'), const Offset(600, 0));
    await tester.pumpAndSettle();

    expect(p.byId('1'), isNull);
    expect(find.text('تراجع'), findsOneWidget);

    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(p.byId('1'), isNotNull);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:driver/models/menu_item.dart';
import 'package:driver/services/menu_parser.dart';
import 'package:driver/utils/app_config.dart';
import 'package:driver/utils/app_theme.dart';
import 'package:driver/utils/menu_icons.dart';
import 'package:driver/widgets/nav_menu.dart';

AppMenuItem item(String key, String label, {AppTab? tab, String? url, String? icon}) => AppMenuItem(
      id: key,
      key: key,
      label: label,
      url: url,
      tab: tab,
      iconName: icon,
    );

Widget wrap(Widget child, {double width = 390, TextDirection dir = TextDirection.rtl}) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Directionality(
        textDirection: dir,
        child: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: child)),
      ),
    );

void main() {
  testWidgets('التاب بار بيتبني من العناصر بنفس الترتيب', (tester) async {
    final items = [
      item('home', 'الرئيسية', tab: AppTab.home, url: '/h'),
      item('trips', 'رحلاتي', tab: AppTab.trips, url: '/t'),
      item('quick_book', 'حجز سريع', tab: AppTab.quickBook, url: '/q'),
      item('notifications', 'الإشعارات', tab: AppTab.notifications, url: '/n'),
      item('account', 'حسابي', tab: AppTab.account, url: '/a'),
    ];

    await tester.pumpWidget(wrap(AppBottomMenu(items: items, currentId: 'home', unread: 3, onSelect: (_) {})));
    await tester.pump();

    for (final i in items) {
      expect(find.text(i.label), findsOneWidget, reason: 'مفقود: ${i.label}');
    }
    // البادج على الإشعارات بس
    expect(find.text('3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5 تابات بأسماء طويلة على شاشة 320 مش بتعمل overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final items = [
      item('home', 'الصفحة الرئيسية', tab: AppTab.home, url: '/h'),
      item('trips', 'الرحلات والحجوزات', tab: AppTab.trips, url: '/t'),
      item('quick_book', 'احجز رحلة', tab: AppTab.quickBook, url: '/q'),
      item('notifications', 'الإشعارات', tab: AppTab.notifications, url: '/n'),
      item('account', 'حسابي', tab: AppTab.account, url: '/a'),
    ];

    await tester.pumpWidget(wrap(AppBottomMenu(items: items, currentId: 'trips', unread: 120, onSelect: (_) {})));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('أكتر من 5 تابات بتتسحب أفقياً بدل ما تزنق', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final items = [
      for (var i = 0; i < 7; i++) item('t$i', 'تاب رقم $i', url: '/p$i'),
    ];

    await tester.pumpWidget(wrap(AppBottomMenu(items: items, currentId: 't0', unread: 0, onSelect: (_) {})));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets('الضغط على تاب بيرجّع الـ id الصح', (tester) async {
    String? tapped;
    final items = [
      item('home', 'الرئيسية', tab: AppTab.home, url: '/h'),
      item('x-wallet', 'المحفظة', url: '/w', icon: 'wallet'),
    ];

    await tester.pumpWidget(wrap(AppBottomMenu(items: items, currentId: 'home', unread: 0, onSelect: (id) => tapped = id)));
    await tester.pump();

    await tester.tap(find.text('المحفظة'));
    await tester.pump();
    expect(tapped, 'x-wallet');
  });

  testWidgets('أيقونة غير معروفة أو رابط صورة ما بتكسرش', (tester) async {
    final items = [
      item('a', 'أ', url: '/a', icon: 'totally_unknown_icon'),
      item('b', 'ب', url: '/b', icon: 'https://cdn.example.com/i.png'),
      item('c', 'ج', url: '/c'),
    ];

    await tester.pumpWidget(wrap(AppBottomMenu(items: items, currentId: 'a', unread: 0, onSelect: (_) {})));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.text('أ'), findsOneWidget);
    expect(find.text('ب'), findsOneWidget);
    expect(find.text('ج'), findsOneWidget);
  });

  testWidgets('من غير أي عنصر مفيش كراش', (tester) async {
    await tester.pumpWidget(wrap(AppBottomMenu(items: const [], currentId: '', unread: 0, onSelect: (_) {})));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('من رد المنيو لحد التاب بار (تكامل)', (tester) async {
    final parsed = MenuParser.parse({
      'status': 1,
      'menu': [
        {'key': 'home', 'title': {'ar': 'الرئيسية', 'en': 'Home'}, 'url': '/driver/webview-auth'},
        {'key': 'my-trips', 'title': 'رحلاتي', 'url': '/driver/trips', 'icon': 'calendar-month'},
        {'key': 'quick_booking', 'title': 'حجز سريع', 'url': '/driver/quick-book'},
        {'key': 'alerts', 'title': 'الإشعارات', 'url': '/driver/notifications'},
        {'key': 'profile', 'title': 'حسابي', 'route': 'account', 'icon': 'person'},
      ],
    }, lang: 'ar');

    await tester.pumpWidget(wrap(AppBottomMenu(items: parsed, currentId: parsed.first.id, unread: 1, onSelect: (_) {})));
    await tester.pump();

    expect(parsed.length, 5);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('حسابي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('known tab icons do not depend on server icon names', () {
    expect(MenuIcons.pair('unknown', tab: AppTab.home), [Icons.home_outlined, Icons.home_rounded]);
    expect(MenuIcons.pair(null, tab: AppTab.trips), [Icons.directions_car_outlined, Icons.directions_car_rounded]);
    expect(MenuIcons.pair('custom-unmapped', tab: AppTab.quickBook), [Icons.add_circle_outline_rounded, Icons.add_circle_rounded]);
    expect(MenuIcons.pair('notifications', tab: AppTab.notifications), [Icons.notifications_none_rounded, Icons.notifications_rounded]);
    expect(MenuIcons.pair('', tab: AppTab.account), [Icons.person_outline_rounded, Icons.person_rounded]);
    expect(MenuIcons.pair('wallet', tab: AppTab.account), [Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded]);
    expect(MenuIcons.pair('unknown')!.first, isNot(Icons.circle_outlined));
    expect(MenuIcons.pair('unknown')!.last, isNot(Icons.circle));
  });

  test('isHighlighted و badgeFor', () {
    expect(isHighlighted(item('q', 'q', tab: AppTab.quickBook)), isTrue);
    expect(isHighlighted(AppMenuItem(id: 'x', key: 'x', label: 'x', highlight: true)), isTrue);
    expect(isHighlighted(item('h', 'h', tab: AppTab.home)), isFalse);
    expect(badgeFor(item('n', 'n', tab: AppTab.notifications), 7), 7);
    expect(badgeFor(item('h', 'h', tab: AppTab.home), 7), 0);
  });
}

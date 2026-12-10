import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:driver/models/menu_item.dart';
import 'package:driver/services/menu_parser.dart';
import 'package:driver/utils/app_config.dart';

List<AppMenuItem> parse(dynamic raw, {String lang = 'ar'}) =>
    MenuParser.parse(raw, lang: lang, fallbackLabel: (k) => 'T:$k');

void main() {
  group('شكل الرد', () {
    test('{status:1, menu:[{key,title,url}]} — الشكل الموثّق', () {
      final items = parse({
        'status': 1,
        'menu': [
          {'key': 'home', 'title': 'الرئيسية', 'url': 'https://x.com/driver/webview-auth?token=t'},
          {'key': 'trips', 'title': 'رحلاتي', 'url': '/driver/trips'},
          {'key': 'quick_book', 'title': 'حجز سريع', 'url': '/driver/quick-book', 'icon': 'add'},
          {'key': 'notifications', 'title': 'الإشعارات', 'url': '/driver/notifications'},
          {'key': 'account', 'title': 'حسابي', 'url': '/driver/account', 'icon': 'person'},
        ],
      });
      expect(items.length, 5);
      expect(items.map((e) => e.key).join(','), 'home,trips,quick_book,notifications,account');
      expect(items[0].tab, AppTab.home);
      expect(items[2].tab, AppTab.quickBook);
      expect(items[4].tab, AppTab.account);
      expect(items[1].url, '/driver/trips');
    });

    test('قايمة في data، وkeys بأسماء slug/code', () {
      final items = parse({
        'status': 1,
        'data': [
          {'slug': 'home', 'name': 'Home', 'link': 'https://a.com/h'},
          {'code': 'my-trips', 'label': 'My Trips', 'path': '/trips'},
        ],
      });
      expect(items.length, 2);
      expect(items[1].tab, AppTab.trips);
      expect(items[0].url, 'https://a.com/h');
      expect(items[1].url, '/trips');
    });

    test('data.items متداخل', () {
      final items = parse({
        'status': 1,
        'data': {
          'items': [
            {'key': 'home', 'title': 'Home', 'url': '/h'},
            {'key': 'account', 'title': 'Account', 'url': '/a'},
          ],
        },
      });
      expect(items.length, 2);
    });

    test('الـ response نفسه List، ومن غير status', () {
      final items = parse([
        {'key': 'home', 'title': 'Home', 'url': '/h'},
        {'key': 'trips', 'title': 'Trips', 'url': '/t'},
      ]);
      expect(items.length, 2);
    });

    test('عنصر واحد مش قايمة', () {
      final items = parse({'status': 1, 'data': {'key': 'home', 'title': 'Home', 'url': '/h'}});
      expect(items.length, 1);
      expect(items[0].key, 'home');
    });
  });

  group('الترجمة', () {
    test('title كـ map بيتقرأ حسب اللغة', () {
      final raw = {
        'menu': [
          {'key': 'home', 'title': {'ar': 'الرئيسية', 'en': 'Home'}, 'url': '/h'},
          {'key': 'trips', 'title_ar': 'رحلاتي', 'title_en': 'My Trips', 'url': '/t'},
        ],
      };
      final ar = parse(raw);
      final en = parse(raw, lang: 'en');
      expect(ar[0].label, 'الرئيسية');
      expect(ar[1].label, 'رحلاتي');
      expect(en[0].label, 'Home');
      expect(en[1].label, 'My Trips');
    });

    test('label ناقص → fallbackLabel، ولو رجّع نفس الـ key بيتنضف', () {
      expect(parse({'menu': [{'key': 'my_account', 'url': '/a'}]})[0].label, 'T:my_account');
      final pretty = MenuParser.parse({'menu': [{'key': 'my_trips', 'url': '/t'}]}, lang: 'ar', fallbackLabel: (k) => k);
      expect(pretty[0].label, 'My trips');
    });
  });

  group('تنضيف العناصر', () {
    test('hidden / enabled:false / visible:"false" بيتشالوا', () {
      final items = parse({
        'menu': [
          {'key': 'home', 'title': 'Home', 'url': '/h'},
          {'key': 'a', 'title': 'A', 'url': '/a', 'hidden': true},
          {'key': 'b', 'title': 'B', 'url': '/b', 'enabled': false},
          {'key': 'c', 'title': 'C', 'url': '/c', 'visible': 'false'},
        ],
      });
      expect(items.length, 1);
    });

    test('الـ id متكرر بيتعالج', () {
      final items = parse({
        'menu': [
          {'key': 'home', 'title': 'H1', 'url': '/h'},
          {'key': 'home', 'title': 'H2', 'url': '/h2'},
        ],
      });
      expect(items.length, 2);
      expect(items[0].id == items[1].id, isFalse);
    });

    test('مجموعة children من غير رابط بتتفك بنفس الترتيب', () {
      final items = parse({
        'menu': [
          {'key': 'group', 'title': 'Main', 'children': [
            {'key': 'home', 'title': 'Home', 'url': '/h'},
            {'key': 'trips', 'title': 'Trips', 'url': '/t'},
          ]},
          {'key': 'other', 'title': 'Other', 'items': [
            {'key': 'account', 'title': 'Account', 'url': '/a'},
          ]},
          {'key': 'help', 'title': 'Help', 'url': '/help'},
        ],
      });
      expect(items.map((e) => e.key).join(','), 'home,trips,account,help');
    });

    test('عنصر من غير url ولا route ولا key بيتشال', () {
      expect(parse({'menu': [{'title': 'Only title'}]}), isEmpty);
    });
  });

  group('ردود غلط أو فاضية', () {
    test('كلها بترجع قايمة فاضية من غير exception', () {
      expect(parse({'status': 1, 'menu': []}), isEmpty);
      expect(parse(null), isEmpty);
      expect(parse('oops'), isEmpty);
      expect(parse(42), isEmpty);
      expect(parse({'status': 1}), isEmpty);
      expect(parse({'status': 0, 'code': 401}), isEmpty);
      expect(parse({'menu': ['a', 'b', 3]}), isEmpty);
      expect(parse({'menu': [[{'key': 'home', 'title': 'H', 'url': '/h'}]]}), isEmpty);
    });
  });

  group('route و Native', () {
    test('route معروف بيطابق تاب، والمش معروف بيفضل عنصر عادي', () {
      final items = parse({
        'menu': [
          {'key': 'x-account', 'title': 'Account', 'route': 'account'},
          {'key': 'x-notif', 'title': 'Notifications', 'route': '/notifications'},
          {'key': 'x-weird', 'title': 'Weird', 'route': 'some_unknown_screen'},
        ],
      });
      expect(items[0].tab, AppTab.account);
      expect(items[1].tab, AppTab.notifications);
      expect(items[2].tab, isNull);
      expect(items.length, 3);
    });

    test('type=native بيتقرأ', () {
      final items = parse({
        'menu': [{'key': 'account', 'title': 'Acc', 'route': 'account', 'type': 'native'}],
      });
      expect(items[0].forceNative, isTrue);
      expect(items[0].isNativeTab, isTrue);
    });
  });

  group('التخزين المحلي', () {
    test('toJson → fromJson بيرجع نفس العناصر', () {
      final original = parse({
        'menu': [
          {'key': 'home', 'title': 'الرئيسية', 'url': '/h', 'icon': 'home'},
          {'key': 'account', 'title': 'حسابي', 'url': '/a', 'icon': 'person'},
          {'key': 'x', 'title': 'X', 'route': 'some_screen'},
        ],
      });
      final restored = AppMenuItem.listFromJson(jsonDecode(jsonEncode([for (final i in original) i.toJson()])));
      expect(restored.length, original.length);
      expect(restored.map((e) => e.id).join(','), original.map((e) => e.id).join(','));
      expect(restored.map((e) => e.label).join(','), original.map((e) => e.label).join(','));
      expect(restored.map((e) => '${e.tab}').join(','), original.map((e) => '${e.tab}').join(','));
      expect(restored.map((e) => e.url).join(','), original.map((e) => e.url).join(','));
    });

    test('كاش خربان أو عنصر ناقص id ما بيكسرش', () {
      expect(AppMenuItem.listFromJson('garbage'), isEmpty);
      expect(AppMenuItem.listFromJson([{'label': 'x'}]), isEmpty);
    });
  });

  group('تطبيع الـ keys', () {
    test('أشكال مختلفة لنفس التاب', () {
      expect(AppTab.fromKey('My Trips'), AppTab.trips);
      expect(AppTab.fromKey('my-trips'), AppTab.trips);
      expect(AppTab.fromKey('MY_TRIPS'), AppTab.trips);
      expect(AppTab.fromKey('/driver/account'), AppTab.account);
      expect(AppTab.fromKey(null), isNull);
      expect(AppTab.fromKey('   '), isNull);
      expect(AppTab.fromKey('something_else'), isNull);
    });
  });
}

# تغييرات: التاب بار والـ Side Menu من GET /driver/menu

التاريخ: 2026-12-07

## الفكرة في سطر

التابات السفلية والقائمة الجانبية بقت تتبني من رد `GET /api/v1/driver/menu` بنفس ترتيب الرد،
ولو الرد فاضي أو مش مفهوم التطبيق بيرجع للتابات القديمة (`AppTab.values`) زي ما هو. مفيش كراش في أي حالة.

## الملفات

### جديد: `lib/models/menu_item.dart`
موديل `AppMenuItem` = عنصر منيو واحد: `id` / `key` / `label` / `url` / `route` / `iconName` / `tab` / `highlight` / `forceNative`.
فيه `toJson` و`fromJson` و`listFromJson` عشان يتخزن محلياً. pure Dart (مفيهوش Flutter) عشان يبقى قابل للاختبار لوحده.
`isNativeTab` هي اللي بتقرر: هل العنصر ده يفتح شاشة Flutter ولا WebView.

### جديد: `lib/services/menu_parser.dart`
`MenuParser.parse(response, lang: ...)` — parser متسامح:
- القايمة ممكن تكون في `items` / `data` / `menu` / `tabs` / `navigation` / `sections` / `list` / `results` / `links` / `children`،
  أو الرد نفسه List، أو `data.menu` / `data.items` متداخل (بينزل 4 مستويات).
- key من: `key` / `slug` / `code` / `menu_key` / `identifier` / `alias` / `id` (الـ id الرقمي بيتجاهل).
- label من: `label` / `title` / `name` / `menu_title` / `text` / `display_name` / `caption`،
  ومترجم لو كان Map (`{ar:.., en:..}`) أو بلاحقة لغة (`title_ar` / `title_en`) أو جوه `translations`.
- icon من: `icon` / `icon_name` / `image` / `icon_url`.
- url من: `url` / `link` / `href` / `path` / `webview_url` / `page_url` / `target_url` / `endpoint`.
- route من: `route` / `screen` / `native_route` / `route_name` / `page`.
- عنصر مخفي (`hidden` / `visible:false` / `enabled:false`) بيتشال.
- مجموعة (`children` / `items`) من غير رابط بتتفك وتتحول عناصر عادية بنفس الترتيب.
- عنصر مالوش url ولا route ولا key معروف بيتشال (مش ممكن يفتح حاجة).
- الـ id المكرر بيتعالج (`home` و`home~2`).
- أي رد غلط/فاضي بيرجع قايمة فاضية، مفيش exception.

### جديد: `lib/widgets/nav_menu.dart`
طلع من `main_screen.dart` عشان يبقى قابل للاختبار:
`AppSideMenu` (القائمة الجانبية)، `AppBottomMenu` (التاب بار)، `TabIcon`، `UnavailableTab`،
ودالتين `isHighlighted(item)` و`badgeFor(item, unread)`.
التصميم نفسه ما اتغيرش (نفس المقاسات والألوان والهيدر)، الفرق إن الاتنين بياخدوا `List<AppMenuItem>`
بنفس الترتيب بدل `AppTab.values`.
لو التابات أكتر من 5، التاب بار بيتسحب أفقياً بدل ما يزنق (العرض ثابت 74 لكل تاب).

### جديد: `lib/utils/menu_icons.dart`
`MenuIcons.pair(name)` بترجع [غير نشط, نشط] و`MenuIcons.single(name)` للأيقونة الواحدة.
بتفهم `home` / `home_rounded` / `home_outline` / `ic_home` / `fa-home` / `mdi:calendar`.
أي اسم مش معروف → أيقونة دائرية افتراضية. ولو الـ icon رابط صورة → `Image.network` (و`errorBuilder` بترجع الأيقونة).
لو زرار الحجز السريع مالوش icon، بياخد `+` زي الأول.

### `lib/utils/app_config.dart`
- `AppTab.normalizeKey(String?)`: `My Trips` / `my-trips` / `/driver/trips` → `my_trips`.
- `AppTab.fromKey(String?)`: بيطابق key أو route على تاب معروف.
- `TabAliases.map`: أسماء بديلة (dashboard→home، profile→account، alerts→notifications، quickbook→quickBook، bookings→trips ...).
- الـ enum نفسه لسه موجود ولسه هو الـ fallback ومرجع المسارات الافتراضية (`tabPaths`) وشاشات Native (`nativeTabs`).

### `lib/providers/auth_provider.dart`
- `List<AppMenuItem> get menuItems` — التابات من المنيو بالترتيب.
- `itemFor(AppTab)` / `menuTitle(AppTab)` (زي الأول).
- `_loadMenu` بقى بيستخدم `MenuParser` بدل قراءة `menu:[{key,title,url}]` بس، ومتسامح مع رد من غير `status`.
  لو الرد فاضي/مش مفهوم: **مش بيمسح** المنيو اللي عندنا.
- بيحفظ الرد كامل في `SharedPreferences` تحت `menu_raw` (وكمان `menu_urls` / `menu_titles` زي الأول).
- `_loadCachedMenu` في `checkLoginStatus` → التابات بتظهر فوراً قبل ما ريكوست المنيو يرجع.
- `urlForItem(item)` + `absoluteUrl(...)`: بيركّب الروابط النسبية على أصل الموقع
  (`/driver/trips` → `https://<host>/driver/trips`)، و`urlFor(AppTab)` لسه شغال زي الأول.
- `logout` بيمسح `menuItems` (و`prefs.clear()` بتمسح `menu_raw`).

### `lib/screens/main_screen.dart`
- التابات بقت `List<AppMenuItem>` من `auth.menuItems`، والـ fallback هو `AppTab.values` لو فاضية.
- التاب المفتوح بقى `String _currentId` بدل `AppTab`، والـ WebView keys بقت map بالـ id
  (`_webKeys` / `_visited`)، فتابات السيرفر الجديدة بتشتغل زي القديمة بالظبط.
- لو المنيو اتغير والتاب المفتوح اختفى → أول تاب (مفيش كراش).
- أول فتحة: بتبدأ من تاب الرئيسية لو موجود في الرد، وإلا أول تاب.
- `_buildTab`: عنصر `isNativeTab` → `AccountScreen` / `NotificationsScreen`، غير كده → `WebTab(urlForItem(item))`.
  عنصر مالوش رابط ومفيش له شاشة → `UnavailableTab` (رسالة "الصفحة غير متاحة" بدل شاشة الخطأ).
- إشعارات FCM للرحلات: بندور على id تاب الرحلات من المنيو بدل `AppTab.trips` الثابت.
- زرار الرجوع والهيدر والترجمة والـ RTL والبادج زي الأول.

### `lib/providers/language_provider.dart`
مفتاح ترجمة جديد `menu_item_unavailable` (ar / en / ur).

### جديد: `test/menu_parser_test.dart` و`test/nav_menu_test.dart`
25 اختبار: أشكال الردود، الترجمة، الحذف والتكرار، children، الردود الغلط، route/native، التخزين المحلي،
وتاب بار فعلي (5 تابات، 7 تابات، شاشة 320، بادج، ضغط، أيقونة مجهولة/رابط صورة، من غير عناصر).

### `assets/.gitkeep`
الـ `pubspec.yaml` بيشاور على `assets/` والـ zip اللي وصلني مفيهوش الفولدر ده (الصور عندك في المشروع الأصلي).
حطيت الفولدر فاضي عشان `flutter build` ما يقعش لو نزّلت المشروع ده لوحده. صورك الحقيقية (اللوجو والسبلاش) مكانها زي ما هي.

## افتراضات عن شكل الرد (اتأكد منها على السيرفر الحقيقي)

1. الشكل الغالب: `{ "status": 1, "menu": [ { "key": "...", "title": "...", "url": "..." } ] }`.
   ولو السيرفر بيبعت `data` أو `items` أو `data.menu` الشغل ماشي برضه.
2. `status` مش شرط يكون 1 — لو مفيش `status` خالص بنقرا الرد عادي، ولو `status` = 0 بنتجاهل الرد.
3. الأسماء البديلة للـ keys (في `TabAliases`) هي اللي بتخلي تاب معروف ياخد شاشته الـ Native ومساره الافتراضي.
   أي key بره القايمة دي بيتعامل معاه كعنصر جديد، وبيفتح `url` بتاعه في WebView.
4. **الأولوية**: لو العنصر تاب معروف و`AppConfig.nativeTabs` بتاعه `true` (حسابي/الإشعارات) → الشاشة الـ Native،
   حتى لو السيرفر بعت `url`. عشان كده `حسابي` فضل شاشة Flutter زي الأول.
   عايزه يفتح ويب؟ خلي `AppConfig.nativeTabs[AppTab.account] = false`.
   وفيه برضه `native: true` أو `type: "native"` من السيرفر بيفرض الشاشة الـ Native.
5. الـ label بيجي من السيرفر بلغة الطلب (`?lang=ar`)، ولو السيرفر مش بيرجّع ترجمة بنستخدم ترجمة التطبيق.
6. لو تاب الحجز السريع (`quick_book` أو `highlight: true`) موجود، بياخد شكل الزرار البرتقالي.
   البادج بيتحط على تاب الإشعارات بس (`notifications` أو أسماءه البديلة).
7. الروابط النسبية بتتركب على أصل `webview_url` الراجع من السيرفر (نفس الدومين).
8. التابات الأكتر من 5 بتتسحب أفقياً في الشريط السفلي.

## الحالة: مبني ولا لأ؟

- `flutter analyze` (Flutter 3.50.2 / Dart 3.14.2): **صفر errors**. الباقي 32 ملاحظة كلها كانت موجودة قبل التغيير
  (deprecation بتاع `package:flutter/material.dart` في نسخة 3.50، `withOpacity`، حقول مش مستخدمة في السبلاش، import مش مستخدم في `notification_service`).
- `flutter test`: **25/25 نجحوا**.
- **ما بنيتش APK ولا جربت على جهاز أو محاكي** (مفيش Android SDK / جهاز في البيئة اللي شغلت فيها)،
  و**ما جربتش على السيرفر الحقيقي** — الردود اللي اتجربت عليها من صنع الاختبارات.

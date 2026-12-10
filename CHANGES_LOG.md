# تغييرات: سجل الطلبات داخل التطبيق (Debug Log)

التاريخ: 2026-12-07

## الفكرة في سطر

التطبيق بقى بيسجل كل request/response في الذاكرة وفي ملف، وفيه شاشة جوه التطبيق
بتعرض السجل وتنسخه بضغطة، عشان أي فشل في الـ API (401 / 404 / Connection error)
يتشخص من الموبايل نفسه من غير ADB ولا لابتوب.

## إزاي توصل للشاشة

1. **السايد منيو** (debug builds بس): عنصر جديد اسمه **"سجل الطلبات"** فوق "تسجيل الخروج".
   ظاهر بس لما `kDebugMode` = true (يعني `flutter run` أو `flutter build apk --debug`).
2. **الضغط المطول ٣ ثواني على اللوجو** — في أي build (debug أو release):
   - اللوجو اللي في هيدر الشاشة الرئيسية.
   - واللوجو اللي في شاشة الدخول (ده الأهم: لو الدخول نفسه فشل، تقدر تفتح السجل
     وتشوف السبب وتبعته قبل ما تعرف تدخل).
   في الحالتين هيحصل هزة خفيفة (haptic) وتفتح الشاشة.

## إزاي تبعت اللوج

- **زرار "نسخ الكل"** في الشاشة → تروح على تليجرام وتلصقه.
- **زرار "مشاركة"** → share sheet بتاعة أندرويد (واتساب/تليجرام/إيميل...).
- **زرار النسخ الصغير جنب كل سطر** → ينسخ السطر ده لوحده (مفيد لو عايز تبعت خطأ واحد).
- الملف على الجهاز: `<مجلد التطبيق>/debug_log.txt` (نفس المسار اللي مكتوب فوق الشاشة،
  وتقدر تدوس عليه ينسخه). الملف بيتبني مع كل طلب، فلو التطبيق قفل فجأة اللوج موجود.

## اللي بيتسجل

| الحالة | السطر |
|---|---|
| كل طلب | `[REQ] POST https://stage.vantzia.com/api/v1/driver/login` + الجسم |
| كل رد | `[RES] 401 (187ms)` + أول 2000 حرف من الجسم |
| أي exception | `[ERR] API: Connection error: ...` + أول 3 سطور من الـ stack |
| معلومات الدخول | `[INFO] LOGIN: base=... \| company_code=... \| محاولات=...` |
| نتيجة الدخول | `[INFO] LOGIN نتيجة: status=... \| message=... \| api_base_url=...` |
| أول 500 حرف من رد اللوجين | `[INFO] LOGIN response[401] أول 500 حرف: {...}` |
| كل خطأ غير متوقع في التطبيق | `[ERR] FlutterError` / `[ERR] Uncaught` |

- **آخر 500 سطر** بس محفوظة في الذاكرة (الأقدم بيتشال).
- **زمن الرد** بالمللي ثانية لكل طلب.
- **الأمان:** الباسورد والـ access_token/refresh_token/token و`Bearer ...` بيتقنّعوا
  (`"password":"***"`) قبل ما يتسجلوا، فاللوج آمن يتبعت زي ما هو. الإيميل وكود الشركة
  بيفضلوا زي ما هما (مش أسرار).

## الجسم كامل (اختياري)

```
flutter run --dart-define=LOG_LEVEL=verbose
flutter build apk --debug --dart-define=LOG_LEVEL=verbose
```
في الوضع العادي الجسم بيتقص على 2000 حرف. مع `verbose` بيتسجل كامل.

## الملفات

### جديد: `lib/services/debug_log.dart`
`DebugLog` (singleton + ChangeNotifier):
- `request() / response() / error() / info()` — التسجيل.
- `entries` (آخر 500)، `exportText()` (نص جاهز للنسخ)، `clear()`.
- تقنيع الأسرار `redact()` + تقصير الجسم `clipBody()` / `clip()`.
- كتابة الملف: `<documents>/debug_log.txt` بـ debounce 200ms، ولو الملف عدّى 512KB
  بيتعاد كتابته بآخر 500 سطر (`rotated`). أي فشل في الملف مش بيأثر على التطبيق.
- `DebugLog.fileLoggingEnabled` بيتقفل في الاختبارات.

### جديد: `lib/screens/debug_log_screen.dart`
شاشة `DebugLogScreen`: قايمة بالعكس (الأحدث فوق)، خط monospace، لون على شمال كل سطر
حسب نوعه (أزرق طلب / أخضر رد / أحمر خطأ / برتقالي معلومة)، نسخ لكل سطر،
وشريط تحت فيه **نسخ الكل / مسح / مشاركة**، وشريط فوق فيه عدد السطور والوضع ومسار الملف.
`DebugLogScreen.open(context)` للفتح من أي مكان.

### جديد: `lib/widgets/hold_to_open_log.dart`
`HoldToOpenLog`: غلاف بيفتح الشاشة لو الضغط استمر ٣ ثواني (`Listener` + `Timer`،
وبيتلغي لو المستخدم شال صبعه). بيشتغل في release كمان.

### معدّل: `lib/services/api_service.dart`
- `_logReq` / `_logRes` بقوا بيسجلوا في `DebugLog` كمان (وقت + URL كامل + status + زمن الرد + الجسم).
- `_logError(label, e, stack)` جديدة، وكل `catch` قديم بقى بينده عليها.
- في `login()`: سطر `[INFO]` فيه الـ base المستخدم و`company_code` (أو "فاضي") وعدد المحاولات،
  وسطر بأول 500 حرف من رد اللوجين لكل محاولة. ده اللي بيوريك إن المحاولة الأولى ضربت 404
  والتانية نجحت (أو العكس).

### معدّل: `lib/screens/login_screen.dart`
- سطر `[INFO]` قبل كل دخول: الـ base الفعلي + كود الشركة (أو "فاضي — دخول بدون كود") + البريد.
- اللوجو بقى `HoldToOpenLog` (ضغط ٣ ثواني = السجل).

### معدّل: `lib/providers/auth_provider.dart`
- سطر بنتيجة الدخول (status/message/api_base_url/company) وسطر بعد النجاح
  (api_base_url + host الـ webview + عدد عناصر المنيو).

### معدّل: `lib/screens/main_screen.dart`
- `_openDebugLog()` وبيتمرر للسايد منيو في debug builds بس.
- لوجو الهيدر بقى `HoldToOpenLog`.

### معدّل: `lib/widgets/nav_menu.dart`
- `AppSideMenu` بقى فيه `onDebugLog` (لو null العنصر مش بيظهر) و`debugLogLabel`.

### معدّل: `lib/providers/language_provider.dart`
- مفتاح ترجمة `request_log` (عربي/إنجليزي/أردو).

### معدّل: `lib/main.dart`
- `await DebugLog.instance.init()` قبل أي حاجة.
- `FlutterError.onError` و`PlatformDispatcher.instance.onError` بيسجلوا في السجل،
  فأي كراش بيبان في الشاشة وفي الملف.

### معدّل: `pubspec.yaml`
- `path_provider: ^2.1.3` (مجلد المستندات لملف اللوج)
- `share_plus: ^7.2.2` (زرار المشاركة)

بعد ما تحط المشروع: `flutter pub get` (ولو عندك مجلد android قديم، اعمل `flutter clean` مرة).

### جديد: `test/debug_log_test.dart`
9 اختبارات: حد 500 سطر، تقصير الجسم على 2000، تقنيع الباسورد/التوكن، زمن الرد،
الأخطاء + الـ stack، `exportText` بالترتيب، `clear`، عرض الشاشة وأزرارها،
وشاشة 390×844 بـ URL وجسم طويل من غير overflow.

## نتيجة الفحص

```
flutter analyze  → 0 errors
   (5 ملاحظات قديمة موجودة قبل التغيير: WillPopScope deprecated في main_screen،
    وحقلين مش مستخدمين في splash_screen، وimport زيادة في notification_service)

flutter test     → All tests passed (35 اختبار)
```

مفيش جهاز/محاكي أندرويد في بيئة الشغل، فالمعاينة البصرية كانت عن طريق render للشاشة
في اختبار (390×844). التخطيط والألوان والـ wrapping وعدم الـ overflow اتأكدوا،
لكن الشكل النهائي على جهاز حقيقي لسه محتاج نظرة منك.

## خطوة مقترحة بعد كده

لما تجرب الدخول وتشوف 404 أو 401 تاني: افتح السجل من لوجو شاشة الدخول،
دوس "نسخ الكل"، وابعت النص. السطر `[REQ]` هيقولنا الـ URL بالحرف و`[RES]` هيقول الرد
بالكامل، وساعتها نعرف إذا المشكلة في الـ base ولا في الـ company_code ولا في الباسورد.


## Patch: redact nested response secrets and restrict long-press access

- JSON response bodies are recursively redacted for access/refresh/auth/ID tokens, FCM tokens, passwords, secrets and API keys, case-insensitively, including JSON encoded inside string values. Redacted values become `***` while preserving JSON values as strings.
- Existing log files are reset on initialization so previously persisted unredacted entries are not carried forward.
- Long-press access to the log is available only in debug builds; release builds render the logo without the gesture.
- Added an export test confirming access-token and FCM-token values do not appear in exported text.

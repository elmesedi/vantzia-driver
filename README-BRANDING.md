# الأيقونة والسبلاش — من مصدر واحد

## الأيقونة (launcher icon)

المصدر: `tool/branding/app_icon_1024.png` (1024×1024، من باك التصميم).

الملفات اللي بتشتغل فعلاً موجودة في `android/app/src/main/res/`:

- `mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher.png` — الأيقونة العادية (48 / 72 / 96 / 144 / 192).
- `mipmap-{...}/ic_launcher_round.png` — الأيقونة الدائرية (مربوطة بـ `android:roundIcon` في المانيفست).
- `mipmap-{...}/ic_launcher_foreground.png` + `mipmap-anydpi-v26/ic_launcher.xml` — الأيقونة التكيّفية (أندرويد 8+).
- `values/ic_launcher_background.xml` — لون خلفية الأيقونة التكيّفية (`#FFFFFF`).

لو الأيقونة اتغيّرت:

```bash
# 1) استبدل الملفات دي بالنسخة الجديدة (نفس المقاسات)
#    tool/branding/app_icon_1024.png
#    tool/branding/app_icon_foreground_432.png   ← اللوجو في النص مع مساحة فاضية حواليها
# 2) أعد توليد الأيقونات
flutter pub get
dart run flutter_launcher_icons
```

`flutter_launcher_icons` مضبوط في `pubspec.yaml` على نفس الملفين، فالنتيجة نفس اللي في الريبو.

أيقونة جوجل بلاي (512): `tool/branding/play-store/ic_launcher-playstore-512.png` — دي اللي ترفعها في Play Console.

## السبلاش

المصدر: `tool/branding/vantzia-logo-2048.png` (اللوجو الملون على شفاف).

```bash
python3 tool/gen_splash.py     # محتاج: pip install pillow
```

بيولّد:

- `drawable-*/splash_logo.png` — سبلاش أندرويد 11 وأقل (لوجو 200dp في النص على أبيض، عن طريق `drawable/launch_background.xml`).
- `drawable-*/splash_icon.png` — سبلاش أندرويد 12+ (كانفس 288dp واللوجو 136dp في النص، عن طريق `values-v31/styles.xml` و `values-night-v31/styles.xml`).
- `assets/vantzia_logo_on_light.png` و `assets/vantzia_logo_on_dark.png` — اللوجو المستخدم جوه فلاتر (سبلاش فلاتر، شاشة الدخول، المنيو، شريط العنوان).

اللون الأبيض في `values/colors.xml` (`launch_bg`) هو نفسه خلفية سبلاش النظام وسبلاش فلاتر،
عشان الانتقال من سبلاش الأندرويد لسبلاش فلاتر يبان كأنه شاشة واحدة.

## ملاحظات

- `assets/icon1-3.png` و `assets/logo1-3.png` و `assets/splash_image.png` مش مستخدمة في أي شاشة
  (حوالي 8 ميجا بتتحسب في حجم الـ APK لأن `pubspec.yaml` بيضم مجلد `assets/` كله). سيبهم لو محتاجهم كمرجع،
  أو شيلهم لو عايز تصغّر الحجم.
- مفيش مجلد `ios/` في المشروع، فنسخة الأيقونات بتاعة iOS محفوظة في `tool/branding/ios/AppIcon.appiconset/`
  ومش مربوطة بأي حاجة.

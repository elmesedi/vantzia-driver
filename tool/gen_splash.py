#!/usr/bin/env python3
"""يولّد كل صور السبلاش من اللوجو الأساسي.

المصدر الوحيد: tool/branding/vantzia-logo-2048.png
المخرجات:
  android/app/src/main/res/drawable-*/splash_logo.png   (سبلاش أندرويد 11 وأقل — لوجو 200dp في النص)
  android/app/src/main/res/drawable-*/splash_icon.png   (سبلاش أندرويد 12+ — كانفس 288dp، لوجو 136dp)
  assets/vantzia_logo_on_light.png                      (اللوجو المستخدم في سبلاش فلاتر وشريط التطبيق)
  assets/vantzia_logo_on_dark.png                       (نفس اللوجو بالأبيض — للهيدر الغامق في شاشة الدخول والمنيو)

التشغيل من جذر المشروع:  python3 tool/gen_splash.py
محتاج Pillow:            pip install pillow
"""

import os
import shutil
import sys

try:
    from PIL import Image
except ImportError:
    sys.exit('محتاج Pillow: pip install pillow')

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BRAND = os.path.join(ROOT, 'tool', 'branding')
RES = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')

MASTER = os.path.join(BRAND, 'vantzia-logo-2048.png')        # اللوجو الملون (خلفية فاتحة)
MASTER_ON_DARK = os.path.join(BRAND, 'vantzia-logo-on-dark-2048.png')  # اللوجو الأبيض (خلفية غامقة)

DENSITIES = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0}
LEGACY_LOGO_WIDTH_DP = 200   # عرض اللوجو في سبلاش أندرويد 11 وأقل
SPLASH_CANVAS_DP = 288       # كانفس سبلاش أندرويد 12
SPLASH_LOGO_WIDTH_DP = 136   # عرض اللوجو جوه كانفس 288dp (أصغر من دايرة 192dp عشان ما يتقصش)


def main():
    if not os.path.exists(MASTER):
        sys.exit(f'مش لاقي اللوجو: {MASTER}')

    master = Image.open(MASTER).convert('RGBA')
    ratio = master.height / master.width

    for density, scale in DENSITIES.items():
        out_dir = os.path.join(RES, f'drawable-{density}')
        os.makedirs(out_dir, exist_ok=True)

        w = int(round(LEGACY_LOGO_WIDTH_DP * scale))
        h = int(round(w * ratio))
        master.resize((w, h), Image.LANCZOS).save(os.path.join(out_dir, 'splash_logo.png'))

        canvas = int(round(SPLASH_CANVAS_DP * scale))
        lw = int(round(SPLASH_LOGO_WIDTH_DP * scale))
        lh = int(round(lw * ratio))
        icon = Image.new('RGBA', (canvas, canvas), (0, 0, 0, 0))
        logo = master.resize((lw, lh), Image.LANCZOS)
        icon.paste(logo, ((canvas - lw) // 2, (canvas - lh) // 2), logo)
        icon.save(os.path.join(out_dir, 'splash_icon.png'))

        print(f'{density}: splash_logo {w}x{h} · splash_icon {canvas}x{canvas} (لوجو {lw}x{lh})')

    assets = os.path.join(ROOT, 'assets')
    shutil.copyfile(MASTER, os.path.join(assets, 'vantzia_logo_on_light.png'))
    if os.path.exists(MASTER_ON_DARK):
        shutil.copyfile(MASTER_ON_DARK, os.path.join(assets, 'vantzia_logo_on_dark.png'))
    print('assets/vantzia_logo_on_light.png + on_dark محدّثين')


if __name__ == '__main__':
    main()

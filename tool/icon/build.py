"""يرسم شعار دليلك (نجمة ثمانية يتوسطها محراب وسراج) ويولّد كل أيقونات أندرويد وiOS والويب.

التشغيل: python tool/icon/build.py   (يحتاج Pillow)
الهندسة نفسها مرسومة داخل التطبيق في lib/widgets/brand.dart
"""
import json
import math
import pathlib

from PIL import Image, ImageChops, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]
PETROL, IVORY, SAFFRON = (14, 58, 70), (244, 248, 246), (227, 161, 58)
WHITE = (255, 255, 255)
SS = 4  # رسم مكبّر ثم تصغير لحواف ناعمة


def star(c, r):
    """تقاطع مربعين: 16 رأساً."""
    inner = r * math.cos(math.pi / 4) / math.cos(math.pi / 8)
    return [(c + (inner if i % 2 else r) * math.sin(i * math.pi / 8),
             c - (inner if i % 2 else r) * math.cos(i * math.pi / 8)) for i in range(16)]


def niche(c, r):
    """محراب مدبّب: قوسان يلتقيان في الرأس."""
    w, spring, bottom, top = r * .30, c - r * .05, c + r * .50, c - r * .52

    def curve(sign):
        x0, y1 = c + sign * w, spring - r * .27
        return [((1 - t) ** 2 * x0 + 2 * t * (1 - t) * x0 + t * t * c,
                 (1 - t) ** 2 * spring + 2 * t * (1 - t) * y1 + t * t * top)
                for t in (i / 40 for i in range(41))]
    return [(c - w, bottom)] + curve(-1) + curve(1)[::-1] + [(c + w, bottom)]


def draw(size, bg, scale, fg=IVORY, hole=PETROL, lamp=SAFFRON):
    n = size * SS
    img = Image.new('RGBA', (n, n), (*bg, 255) if bg else (*fg, 0))
    d = ImageDraw.Draw(img)
    c, r = n / 2, n / 2 * scale
    d.polygon(star(c, r), fill=(*fg, 255))
    d.polygon(niche(c, r), fill=(*hole, 255) if hole else (*fg, 0))
    q, y = r * .115, c + r * .12
    d.polygon([(c, y - q * 1.5), (c + q, y), (c, y + q * 1.5), (c - q, y)], fill=(*lamp, 255))
    return img.resize((size, size), Image.LANCZOS)


def rounded(img, frac=.22):
    n = img.width * SS
    mask = Image.new('L', (n, n), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, n - 1, n - 1], n * frac, fill=255)
    img.putalpha(ImageChops.multiply(img.getchannel('A'), mask.resize(img.size, Image.LANCZOS)))
    return img


def save(img, path, opaque=False):
    p = ROOT / path
    p.parent.mkdir(parents=True, exist_ok=True)
    (img.convert('RGB') if opaque else img).save(p, optimize=True)


res = 'android/app/src/main/res'
for name, k in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
    save(rounded(draw(int(48 * k), PETROL, .74)), f'{res}/mipmap-{name}/ic_launcher.png')
    save(draw(int(108 * k), None, .50), f'{res}/drawable-{name}/ic_launcher_foreground.png')
    save(draw(int(108 * k), None, .50, WHITE, None, WHITE),
         f'{res}/drawable-{name}/ic_launcher_monochrome.png')
    save(draw(int(24 * k), None, .94, WHITE, None, WHITE),
         f'{res}/drawable-{name}/ic_notification.png')

ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for im in json.loads((ROOT / ios / 'Contents.json').read_text(encoding='utf-8'))['images']:
    if im.get('filename'):
        px = round(float(im['size'].split('x')[0]) * int(im['scale'][0]))
        save(draw(px, PETROL, .72), f"{ios}/{im['filename']}", opaque=True)

for px in (192, 512):
    save(rounded(draw(px, PETROL, .74)), f'web/icons/Icon-{px}.png')
    save(draw(px, PETROL, .58), f'web/icons/Icon-maskable-{px}.png', opaque=True)
save(rounded(draw(32, PETROL, .86)), 'web/favicon.png')
save(draw(512, PETROL, .72), 'tool/icon/store_512.png', opaque=True)

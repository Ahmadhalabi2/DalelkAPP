"""يضع أرقام أميري (٠-٩) داخل خطوط الواجهة والعناوين.

في الخطوط الأصلية تشبه ٥ و١ حرفي O وI اللاتينيين.
DalelkSans هو IBM Plex Sans Arabic بعد هذا التعديل، واسمه مغيّر لأن رخصته تحجز اسم Plex.

  python tool/fonts/digits.py Amiri-Bold.ttf
الملف من https://github.com/google/fonts/tree/main/ofl/amiri. يمكن إعادة التشغيل بأمان.
"""
import sys
from pathlib import Path

from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

FONTS = Path(__file__).parents[2] / "assets/fonts"
ADVANCE = 490  # عرض واحد لكل الأرقام، فلا تهتز العدّادات
RAISE = 85  # أرقام أميري تنزل تحت السطر


def patch(target, source, family=None):
    path = FONTS / target
    font, src = TTFont(path), TTFont(source)
    glyphs, cmap, src_cmap = src.getGlyphSet(), font.getBestCmap(), src.getBestCmap()
    for code in range(0x660, 0x66A):
        name, glyph = cmap[code], glyphs[src_cmap[code]]
        pen = TTGlyphPen(None)
        glyph.draw(TransformPen(pen, (1, 0, 0, 1, (ADVANCE - glyph.width) / 2, RAISE)))
        new = font["glyf"][name] = pen.glyph()
        new.recalcBounds(font["glyf"])
        font["hmtx"][name] = (ADVANCE, new.xMin)
        if "gvar" in font:
            font["gvar"].variations[name] = []
    if family:
        for r in font["name"].names:
            if r.nameID in (1, 3, 4, 6, 16):
                text = r.toUnicode().replace("IBM Plex Sans Arabic", family)
                text = text.replace("IBMPlexSansArabic", family.replace(" ", ""))
                font["name"].setName(text, r.nameID, r.platformID, r.platEncID, r.langID)
    font.save(path)


bold = sys.argv[1]
patch("DalelkSans-Regular.ttf", FONTS / "Amiri-Regular.ttf", "Dalelk Sans")
patch("DalelkSans-SemiBold.ttf", bold, "Dalelk Sans")
patch("ReemKufi.ttf", bold)

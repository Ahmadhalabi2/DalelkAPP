"""يبني assets/tafsir/muyassar.txt: التفسير الميسّر، سطر لكل آية بترتيب المصحف.

المصدر QuranEnc.com (مجمع الملك فهد). رخصته تشترط ألا يُعدَّل النص،
وأن يُذكر الناشر والمصدر ورقم الإصدار، وهي مذكورة في شاشة التفسير.
التشغيل: python tool/tafsir/build.py
"""
import http.client
import json
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).parents[2]
URL = "https://quranenc.com/api/v1/translation/sura/arabic_moyassar/"


def sura(n):
    request = urllib.request.Request(URL + str(n), headers={"User-Agent": "tafsir-build/1.0"})
    for attempt in range(5):
        try:
            with urllib.request.urlopen(request, timeout=60) as r:
                return json.load(r)["result"]
        except (OSError, http.client.HTTPException):
            if attempt == 4:
                raise


quran = json.loads((ROOT / "tool/quran/quran_uthmani.json").read_text(encoding="utf-8"))
with ThreadPoolExecutor(4) as pool:
    suras = list(pool.map(sura, range(1, 115)))
lines = []
for ours, theirs in zip(quran["data"]["surahs"], suras, strict=True):
    assert [a["numberInSurah"] for a in ours["ayahs"]] == [int(a["aya"]) for a in theirs]
    for a in theirs:
        # أسطر النص الداخلية تُحفظ كعلامة ↵ ليبقى كل سطر آية
        text = a["translation"].replace("\r", "").strip()
        assert text and "↵" not in text
        lines.append(text.replace("\n", "↵"))
path = ROOT / "assets/tafsir/muyassar.txt"
path.write_text("\n".join(lines), encoding="utf-8", newline="\n")
print(len(lines), path.stat().st_size)

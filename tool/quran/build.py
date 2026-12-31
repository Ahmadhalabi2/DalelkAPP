"""يبني assets/quran/quran.txt من المصدر الكامل quran_uthmani.json.

سطر السورة:  #رقم|مكية؟|عدد الآيات
سطر الآية:   صفحة|جزء|ربع الحزب|النص   (بلا أي تعديل على النص)
التشغيل: python tool/quran/build.py
"""
import json, pathlib
here = pathlib.Path(__file__).parent
src = json.loads((here / 'quran_uthmani.json').read_text(encoding='utf-8'))
out = []
for s in src['data']['surahs']:
    out.append(f"#{s['number']}|{int(s['revelationType'] == 'Meccan')}|{len(s['ayahs'])}")
    for i, a in enumerate(s['ayahs'], 1):
        assert a['numberInSurah'] == i and '\n' not in a['text'] and '|' not in a['text']
        out.append(f"{a['page']}|{a['juz']}|{a['hizbQuarter']}|{a['text']}")
path = here.parent.parent / 'assets' / 'quran' / 'quran.txt'
path.write_text('\n'.join(out), encoding='utf-8', newline='\n')
print(len(out), path.stat().st_size)

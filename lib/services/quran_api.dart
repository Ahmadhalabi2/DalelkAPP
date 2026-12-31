import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../utils/arabic_text.dart';

/// المصحف كاملاً من ملف داخل التطبيق: لا إنترنت، ويُقرأ مرة واحدة في الخلفية.
class QuranApi {
  static const int totalPages = 604;

  static int getJuzStartPage(int juz) => switch (juz) {
        <= 1 => 1,
        7 => 121,
        11 => 201,
        _ => (juz - 1) * 20 + 2,
      };

  static Future<Quran>? _quran;

  static Future<Quran> load() => _quran ??= () async {
        final raw = await rootBundle.loadString('assets/quran/quran.txt',
            cache: false);
        return compute(parseQuran, raw);
      }()
          .catchError((Object e) {
        _quran = null; // تُعاد المحاولة في الطلب التالي
        throw e;
      });
}

class Quran {
  final List<Surah> surahs;

  /// الفهرس 0 هو الصفحة 1.
  final List<List<Ayah>> pages;
  const Quran(this.surahs, this.pages);

  List<Ayah> page(int number) => pages[number - 1];

  Ayah ayah(int surah, int number) {
    for (var p = surahs[surah - 1].startPage; ; p++) {
      for (final a in page(p)) {
        if (a.surahNumber == surah && a.numberInSurah == number) return a;
      }
    }
  }
}

/// الصيغة موصوفة في tool/quran/build.py.
Quran parseQuran(String raw) {
  final surahs = <Surah>[];
  final pages = List.generate(QuranApi.totalPages, (_) => <Ayah>[]);
  late List<String> head;
  var number = 0, inSurah = 0;
  for (final line in raw.split('\n')) {
    final f = line.split('|');
    if (line.startsWith('#')) {
      head = f;
      number = int.parse(f[0].substring(1));
      inSurah = 0;
      continue;
    }
    inSurah++;
    final page = int.parse(f[0]), juz = int.parse(f[1]);
    if (inSurah == 1) {
      surahs.add(Surah(
        number: number,
        isMeccan: head[1] == '1',
        ayahCount: int.parse(head[2]),
        startPage: page,
        juz: juz,
      ));
    }
    pages[page - 1].add(Ayah(
      text: inSurah == 1 && number != 1 ? stripBasmala(f[3]) : f[3],
      numberInSurah: inSurah,
      surahNumber: number,
      juzNumber: juz,
      hizbQuarter: int.parse(f[2]),
      pageNumber: page,
    ));
  }
  return Quran(surahs, pages);
}

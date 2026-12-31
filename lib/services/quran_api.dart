import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../utils/arabic_text.dart';

/// بيانات المصحف من الملف المرفق مع التطبيق (تعمل بدون إنترنت).
class QuranApi {
  static const int totalPages = 604;

  // بداية كل جزء في مصحف المدينة: 1، ثم 22، 42، ... مع استثناء الجزأين 7 و11
  static int getJuzStartPage(int juz) => switch (juz) {
        <= 1 => 1,
        7 => 121,
        11 => 201,
        _ => (juz - 1) * 20 + 2,
      };

  static Future<List<dynamic>>? _raw;
  static Future<Map<int, List<Ayah>>>? _pages;

  static Future<List<dynamic>> _surahsJson() => _raw ??= () async {
        final s = await rootBundle.loadString('assets/json/quran_uthmani.json');
        return (json.decode(s)['data']['surahs'] as List);
      }();

  static Future<List<Surah>> getAllSurahs() async =>
      [for (final s in await _surahsJson()) Surah.fromJson(s)];

  /// الآيات مجمّعة حسب رقم الصفحة — تُحسب مرة واحدة ثم تبقى في الذاكرة.
  static Future<Map<int, List<Ayah>>> getAllPagesAyahs() =>
      _pages ??= _surahsJson().then(_groupByPage);

  static Map<int, List<Ayah>> _groupByPage(List<dynamic> surahs) {
    final pages = <int, List<Ayah>>{};
    for (final surah in surahs) {
      final int surahNumber = surah['number'];
      for (final a in surah['ayahs']) {
        final ayah = Ayah.fromJson(a, surahNumber);
        final hasBasmala = ayah.numberInSurah == 1 && surahNumber != 1;
        pages.putIfAbsent(ayah.pageNumber, () => []).add(hasBasmala
            ? ayah.copyWith(text: stripBasmala(ayah.text))
            : ayah);
      }
    }
    return pages;
  }
}

import 'package:flutter/services.dart';
import '../models/models.dart';
import 'quran_api.dart';

/// التفسير الميسّر كاملاً من ملف داخل التطبيق (tool/tafsir/build.py).
class Tafsir {
  /// رخصة المصدر تشترط ذكر الناشر والمصدر والإصدار.
  static const credit =
      'التفسير الميسّر، مجمع الملك فهد لطباعة المصحف الشريف. المصدر QuranEnc.com، الإصدار 1.0.1';

  static Future<List<String>>? _lines;

  static Future<String> of(Quran quran, Ayah a) async {
    final lines = await (_lines ??= rootBundle
        .loadString('assets/tafsir/muyassar.txt', cache: false)
        .then((raw) => raw.split('\n'))
        .catchError((Object e) {
      _lines = null; // تُعاد المحاولة في الطلب التالي
      throw e;
    }));
    final before = quran.surahs
        .take(a.surahNumber - 1)
        .fold(0, (sum, s) => sum + s.ayahCount);
    return lines[before + a.numberInSurah - 1].replaceAll('↵', '\n');
  }
}

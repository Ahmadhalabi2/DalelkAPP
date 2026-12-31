import 'dart:convert';
import 'dart:io';

import 'package:dalelk/services/quran_api.dart';
import 'package:dalelk/utils/arabic_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late Quran quran;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
    quran = await QuranApi.load();
  });

  test('نص المصحف مطابق للمصدر حرفاً بحرف', () {
    final source = jsonDecode(
        File('tool/quran/quran_uthmani.json').readAsStringSync());
    var i = 0;
    final ours = [for (final p in quran.pages) ...p];
    for (final s in source['data']['surahs']) {
      expect(quran.surahs[s['number'] - 1].ayahCount, (s['ayahs'] as List).length);
      for (final a in s['ayahs']) {
        final mine = ours[i++];
        final raw = (a['text'] as String).replaceAll('\uFEFF', '').trim();
        final want = a['numberInSurah'] == 1 && s['number'] != 1
            ? stripBasmala(raw) : raw;
        expect(mine.text, want, reason: '${s['number']}:${a['numberInSurah']}');
        expect((mine.surahNumber, mine.numberInSurah, mine.pageNumber, mine.juzNumber),
            (s['number'], a['numberInSurah'], a['page'], a['juz']));
      }
    }
    expect(i, 6236);
    expect(ours.length, 6236);
  });

  test('بداية كل جزء صحيحة', () {
    for (var j = 1; j <= 30; j++) {
      final p = QuranApi.getJuzStartPage(j);
      expect(quran.page(p).any((a) => a.juzNumber == j), isTrue, reason: '$j');
      if (j > 1) {
        expect(quran.page(p - 1).any((a) => a.juzNumber == j), isFalse, reason: '$j');
      }
    }
  });

  test('خط المصحف يرسم علامات الضبط فوق الحرف وليس كرمز مستقل', () {
    double width(String text) => (TextPainter(
          text: TextSpan(
              text: text,
              style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 40)),
          textDirection: TextDirection.rtl,
        )..layout())
            .width;
    for (final mark in ['\u06DF', '\u06E0', '\u06E3', '\u06EB', '\u06EC']) {
      expect(width('نو$mark'), closeTo(width('نو'), 4),
          reason: 'U+${mark.codeUnitAt(0).toRadixString(16)}');
    }
  });
}

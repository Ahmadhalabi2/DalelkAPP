import 'package:dalelk/models/models.dart';
import 'package:dalelk/services/quran_api.dart';
import 'package:dalelk/utils/arabic_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<int, List<Ayah>> pages;
  late List<(Ayah, FoldedText)> ayahs;

  setUpAll(() async {
    pages = await QuranApi.getAllPagesAyahs();
    ayahs = [
      for (final p in pages.values)
        for (final a in p) (a, FoldedText(a.text)),
    ];
  });

  List<Ayah> search(String q) {
    final r = arabicQuery(q)!;
    return [for (final (a, f) in ayahs) if (f.contains(r)) a];
  }

  bool finds(String q, int surah, int ayah) => search(q)
      .any((a) => a.surahNumber == surah && a.numberInSurah == ayah);

  test('المصحف كامل', () {
    expect(ayahs.length, 6236);
    expect(pages.length, QuranApi.totalPages);
  });

  test('الكتابة الإملائية تجد الرسم العثماني', () {
    expect(finds('الحمد لله رب العالمين', 1, 2), isTrue);
    expect(finds('الرحمن الرحيم', 1, 3), isTrue);
    expect(finds('ذلك الكتاب لا ريب فيه', 2, 2), isTrue);
    expect(finds('ويقيمون الصلاة', 2, 3), isTrue);
    expect(finds('يا أيها الذين آمنوا', 2, 104), isTrue);
    expect(finds('إن الله مع الصابرين', 2, 153), isTrue);
    expect(finds('الله لا إله إلا هو الحي القيوم', 2, 255), isTrue);
    expect(finds('السماوات والأرض', 2, 255), isTrue);
    expect(finds('إبراهيم', 2, 124), isTrue);
    expect(finds('الليل', 3, 190), isTrue);
    expect(finds('شيئا', 2, 48), isTrue);
    expect(finds('قل هو الله أحد', 112, 1), isTrue);
  });

  test('لا يخلط بين قال وقل', () {
    expect(finds('قال', 112, 1), isFalse);
  });

  test('التمييز يقع على الكلمة الصحيحة بتشكيلها', () {
    final a = ayahs.firstWhere(
        (x) => x.$1.surahNumber == 1 && x.$1.numberInSurah == 2);
    final (s, e) = a.$2.firstMatch(arabicQuery('العالمين')!)!;
    expect(FoldedText(a.$1.text.substring(s, e)).contains(arabicQuery('العالمين')!),
        isTrue);
    expect(a.$1.text.substring(s, e).contains(' '), isFalse);
    expect(e, a.$1.text.length);
  });

  test('استعلام فارغ أو تشكيل فقط', () {
    expect(arabicQuery('   '), isNull);
    expect(arabicQuery('\u064E'), isNull);
  });

  test('أسماء السور قابلة للبحث', () {
    for (final q in ['الكهف', 'الفاتحة', 'الرحمن', 'ال عمران', 'يس']) {
      final r = arabicQuery(q)!;
      expect([for (var i = 1; i <= 114; i++) i].any(
          (i) => FoldedText(Ayah.getSurahName(i)).contains(r)), isTrue,
          reason: q);
    }
  });

  test('البسملة تُحذف كاملة من أول كل سورة ولا يبقى منها شيء', () {
    final basmala = arabicQuery('بسم الله الرحمن الرحيم')!;
    for (final (a, f) in ayahs) {
      if (a.numberInSurah != 1) continue;
      if (a.surahNumber == 1) {
        expect(f.contains(basmala), isTrue);
      } else {
        expect(f.contains(basmala), isFalse, reason: '${a.surahNumber}');
        expect(RegExp(r'^[ء-ي\u0671]').hasMatch(a.text), isTrue,
            reason: 'سورة ${a.surahNumber}: ${a.text}');
      }
    }
    // بسملة سورة النمل داخل الآية يجب أن تبقى
    expect(finds('بسم الله الرحمن الرحيم', 27, 30), isTrue);
  });

  test('بداية كل جزء تطابق بيانات المصحف', () {
    for (var juz = 1; juz <= 30; juz++) {
      final first = ayahs.firstWhere((x) => x.$1.juzNumber == juz).$1;
      expect(QuranApi.getJuzStartPage(juz), first.pageNumber, reason: '$juz');
    }
  });

  test('علامة الوقف تلتصق بالكلمة السابقة ويبقى الفراغ بعدها', () {
    expect(attachWaqfMarks('رَيْبَ \u06DB فِيهِ \u06DB هُدًى'),
        'رَيْبَ\u06DB فِيهِ\u06DB هُدًى');
  });
}

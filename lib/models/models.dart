import '../utils/arabic_text.dart';

const _surahNames = [
  'الفاتحة', 'البقرة', 'آل عمران', 'النساء', 'المائدة', 'الأنعام', 'الأعراف',
  'الأنفال', 'التوبة', 'يونس', 'هود', 'يوسف', 'الرعد', 'إبراهيم',
  'الحجر', 'النحل', 'الإسراء', 'الكهف', 'مريم', 'طه', 'الأنبياء',
  'الحج', 'المؤمنون', 'النور', 'الفرقان', 'الشعراء', 'النمل', 'القصص',
  'العنكبوت', 'الروم', 'لقمان', 'السجدة', 'الأحزاب', 'سبأ', 'فاطر',
  'يس', 'الصافات', 'ص', 'الزمر', 'غافر', 'فصلت', 'الشورى',
  'الزخرف', 'الدخان', 'الجاثية', 'الأحقاف', 'محمد', 'الفتح', 'الحجرات',
  'ق', 'الذاريات', 'الطور', 'النجم', 'القمر', 'الرحمن', 'الواقعة',
  'الحديد', 'المجادلة', 'الحشر', 'الممتحنة', 'الصف', 'الجمعة', 'المنافقون',
  'التغابن', 'الطلاق', 'التحريم', 'الملك', 'القلم', 'الحاقة', 'المعارج',
  'نوح', 'الجن', 'المزمل', 'المدثر', 'القيامة', 'الإنسان', 'المرسلات',
  'النبأ', 'النازعات', 'عبس', 'التكوير', 'الانفطار', 'المطففين', 'الانشقاق',
  'البروج', 'الطارق', 'الأعلى', 'الغاشية', 'الفجر', 'البلد', 'الشمس',
  'الليل', 'الضحى', 'الشرح', 'التين', 'العلق', 'القدر', 'البينة',
  'الزلزلة', 'العاديات', 'القارعة', 'التكاثر', 'العصر', 'الهمزة', 'الفيل',
  'قريش', 'الماعون', 'الكوثر', 'الكافرون', 'النصر', 'المسد', 'الإخلاص',
  'الفلق', 'الناس',
];

class Surah {
  final int number;
  final bool isMeccan;
  final int ayahCount;
  final int startPage;
  final int juz;

  const Surah({
    required this.number,
    required this.isMeccan,
    required this.ayahCount,
    required this.startPage,
    required this.juz,
  });

  String get name => Ayah.getSurahName(number);
}

class Ayah {
  final String text;
  final int numberInSurah;
  final int surahNumber;
  final int juzNumber;
  final int hizbQuarter;
  final int pageNumber;

  const Ayah({
    required this.text,
    required this.numberInSurah,
    required this.surahNumber,
    required this.juzNumber,
    required this.hizbQuarter,
    required this.pageNumber,
  });

  String get surahName => getSurahName(surahNumber);

  /// النص للعرض: علامات الوقف ملتصقة بكلماتها. البحث والنسخ على [text].
  String get displayText => attachWaqfMarks(text);

  static String getSurahName(int surahNumber) => _surahNames[surahNumber - 1];
}

class Zikr {
  final String text;
  final int count;
  final String? benefit;
  final String? reference;
  final String? category;

  Zikr({
    required this.text,
    required this.count,
    this.benefit,
    this.reference,
    this.category,
  });
}

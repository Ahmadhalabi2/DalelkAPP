class Surah {
  final int number;
  final String name;
  final String englishName;
  final String revelationType;
  final int numberOfAyahs;
  final int juz; // رقم الجزء

  Surah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.revelationType,
    required this.numberOfAyahs,
    required this.juz,
  });

  factory Surah.fromJson(Map<String, dynamic> json) {
    return Surah(
      number: json['number'],
      name: json['name'],
      englishName: json['englishName'],
      revelationType: json['revelationType'],
      numberOfAyahs: json['numberOfAyahs'],
      juz: _getJuzNumber(json['number']),
    );
  }

  static int _getJuzNumber(int surahNumber) {
    // Accurate Juz mapping based on standard Mushaf (Hafs 'an 'Asim)
    const juzMap = {
      1:  1,   // الفاتحة      - الجزء 1
      2:  1,   // البقرة       - الجزء 1 (تبدأ في الجزء 1 وتمتد لـ 2)
      3:  3,   // آل عمران    - الجزء 3
      4:  4,   // النساء       - الجزء 4
      5:  6,   // المائدة      - الجزء 6
      6:  7,   // الأنعام      - الجزء 7
      7:  8,   // الأعراف      - الجزء 8
      8:  9,   // الأنفال      - الجزء 9
      9:  10,  // التوبة       - الجزء 10
      10: 11,  // يونس         - الجزء 11
      11: 11,  // هود          - الجزء 11-12
      12: 12,  // يوسف         - الجزء 12
      13: 13,  // الرعد        - الجزء 13
      14: 13,  // إبراهيم      - الجزء 13
      15: 14,  // الحجر        - الجزء 14
      16: 14,  // النحل        - الجزء 14
      17: 15,  // الإسراء      - الجزء 15
      18: 15,  // الكهف        - الجزء 15-16
      19: 16,  // مريم         - الجزء 16
      20: 16,  // طه           - الجزء 16
      21: 17,  // الأنبياء     - الجزء 17
      22: 17,  // الحج         - الجزء 17
      23: 18,  // المؤمنون     - الجزء 18
      24: 18,  // النور        - الجزء 18
      25: 18,  // الفرقان      - الجزء 18-19
      26: 19,  // الشعراء      - الجزء 19
      27: 19,  // النمل        - الجزء 19-20
      28: 20,  // القصص        - الجزء 20
      29: 20,  // العنكبوت     - الجزء 20-21
      30: 21,  // الروم        - الجزء 21
      31: 21,  // لقمان        - الجزء 21
      32: 21,  // السجدة       - الجزء 21
      33: 21,  // الأحزاب      - الجزء 21-22
      34: 22,  // سبأ          - الجزء 22
      35: 22,  // فاطر         - الجزء 22
      36: 22,  // يس           - الجزء 22-23
      37: 23,  // الصافات      - الجزء 23
      38: 23,  // ص            - الجزء 23
      39: 23,  // الزمر        - الجزء 23-24
      40: 24,  // غافر         - الجزء 24
      41: 24,  // فصلت         - الجزء 24-25
      42: 25,  // الشورى       - الجزء 25
      43: 25,  // الزخرف       - الجزء 25
      44: 25,  // الدخان       - الجزء 25
      45: 25,  // الجاثية      - الجزء 25
      46: 26,  // الأحقاف      - الجزء 26
      47: 26,  // محمد         - الجزء 26
      48: 26,  // الفتح        - الجزء 26
      49: 26,  // الحجرات      - الجزء 26
      50: 26,  // ق            - الجزء 26
      51: 26,  // الذاريات     - الجزء 26-27
      52: 27,  // الطور        - الجزء 27
      53: 27,  // النجم        - الجزء 27
      54: 27,  // القمر        - الجزء 27
      55: 27,  // الرحمن       - الجزء 27
      56: 27,  // الواقعة      - الجزء 27
      57: 27,  // الحديد       - الجزء 27
      58: 28,  // المجادلة     - الجزء 28
      59: 28,  // الحشر        - الجزء 28
      60: 28,  // الممتحنة     - الجزء 28
      61: 28,  // الصف         - الجزء 28
      62: 28,  // الجمعة       - الجزء 28
      63: 28,  // المنافقون    - الجزء 28
      64: 28,  // التغابن      - الجزء 28
      65: 28,  // الطلاق       - الجزء 28
      66: 28,  // التحريم      - الجزء 28-29
      67: 29,  // الملك        - الجزء 29
      68: 29,  // القلم        - الجزء 29
      69: 29,  // الحاقة       - الجزء 29
      70: 29,  // المعارج      - الجزء 29
      71: 29,  // نوح          - الجزء 29
      72: 29,  // الجن         - الجزء 29
      73: 29,  // المزمل       - الجزء 29
      74: 29,  // المدثر       - الجزء 29
      75: 29,  // القيامة      - الجزء 29
      76: 29,  // الإنسان      - الجزء 29
      77: 29,  // المرسلات     - الجزء 29
      78: 30,  // النبأ        - الجزء 30
      79: 30,  // النازعات     - الجزء 30
      80: 30,  // عبس          - الجزء 30
      81: 30,  // التكوير      - الجزء 30
      82: 30,  // الانفطار     - الجزء 30
      83: 30,  // المطففين     - الجزء 30
      84: 30,  // الانشقاق     - الجزء 30
      85: 30,  // البروج       - الجزء 30
      86: 30,  // الطارق       - الجزء 30
      87: 30,  // الأعلى       - الجزء 30
      88: 30,  // الغاشية      - الجزء 30
      89: 30,  // الفجر        - الجزء 30
      90: 30,  // البلد        - الجزء 30
      91: 30,  // الشمس        - الجزء 30
      92: 30,  // الليل        - الجزء 30
      93: 30,  // الضحى        - الجزء 30
      94: 30,  // الشرح        - الجزء 30
      95: 30,  // التين        - الجزء 30
      96: 30,  // العلق        - الجزء 30
      97: 30,  // القدر        - الجزء 30
      98: 30,  // البينة       - الجزء 30
      99: 30,  // الزلزلة      - الجزء 30
      100: 30, // العاديات     - الجزء 30
      101: 30, // القارعة      - الجزء 30
      102: 30, // التكاثر      - الجزء 30
      103: 30, // العصر        - الجزء 30
      104: 30, // الهمزة       - الجزء 30
      105: 30, // الفيل        - الجزء 30
      106: 30, // قريش         - الجزء 30
      107: 30, // الماعون      - الجزء 30
      108: 30, // الكوثر       - الجزء 30
      109: 30, // الكافرون     - الجزء 30
      110: 30, // النصر        - الجزء 30
      111: 30, // المسد        - الجزء 30
      112: 30, // الإخلاص      - الجزء 30
      113: 30, // الفلق        - الجزء 30
      114: 30, // الناس        - الجزء 30
    };
    return juzMap[surahNumber] ?? 1;
  }
}

class Ayah {
  final int number;
  final String text;
  final int numberInSurah;
  final int surahNumber;
  final int juzNumber;
  final int hizbNumber;
  final int pageNumber;
  final String? surahName;

  Ayah({
    required this.number,
    required this.text,
    required this.numberInSurah,
    required this.surahNumber,
    required this.juzNumber,
    required this.hizbNumber,
    required this.pageNumber,
    this.surahName,
  });

  factory Ayah.fromJson(Map<String, dynamic> json, int surahNumber) {
    return Ayah(
      number: json['number'],
      text: json['text'],
      numberInSurah: json['numberInSurah'],
      surahNumber: surahNumber,
      juzNumber: json['juz'] ?? 1,
      hizbNumber: json['hizbQuarter'] ?? 1,
      pageNumber: json['page'] ?? 1,
      surahName: getSurahName(surahNumber),
    );
  }

  static String getSurahName(int surahNumber) {
    const surahNames = {
      1: "الفاتحة",
      2: "البقرة",
      3: "آل عمران",
      4: "النساء",
      5: "المائدة",
      6: "الأنعام",
      7: "الأعراف",
      8: "الأنفال",
      9: "التوبة",
      10: "يونس",
      11: "هود",
      12: "يوسف",
      13: "الرعد",
      14: "ابراهيم",
      15: "الحجر",
      16: "النحل",
      17: "الإسراء",
      18: "الكهف",
      19: "مريم",
      20: "طه",
      21: "الأنبياء",
      22: "الحج",
      23: "المؤمنون",
      24: "النور",
      25: "الفرقان",
      26: "الشعراء",
      27: "النمل",
      28: "القصص",
      29: "العنكبوت",
      30: "الروم",
      31: "لقمان",
      32: "السجدة",
      33: "الأحزاب",
      34: "سبأ",
      35: "فاطر",
      36: "يس",
      37: "الصافات",
      38: "ص",
      39: "الزمر",
      40: "غافر",
      41: "فصلت",
      42: "الشورى",
      43: "الزخرف",
      44: "الدخان",
      45: "الجاثية",
      46: "الأحقاف",
      47: "محمد",
      48: "الفتح",
      49: "الحجرات",
      50: "ق",
      51: "الذاريات",
      52: "الطور",
      53: "النجم",
      54: "القمر",
      55: "الرحمن",
      56: "الواقعة",
      57: "الحديد",
      58: "المجادلة",
      59: "الحشر",
      60: "الممتحنة",
      61: "الصف",
      62: "الجمعة",
      63: "المنافقون",
      64: "التغابن",
      65: "الطلاق",
      66: "التحريم",
      67: "الملك",
      68: "القلم",
      69: "الحاقة",
      70: "المعارج",
      71: "نوح",
      72: "الجن",
      73: "المزمل",
      74: "المدثر",
      75: "القيامة",
      76: "الإنسان",
      77: "المرسلات",
      78: "النبأ",
      79: "النازعات",
      80: "عبس",
      81: "التكوير",
      82: "الانفطار",
      83: "المطففين",
      84: "الانشقاق",
      85: "البروج",
      86: "الطارق",
      87: "الأعلى",
      88: "الغاشية",
      89: "الفجر",
      90: "البلد",
      91: "الشمس",
      92: "الليل",
      93: "الضحى",
      94: "الشرح",
      95: "التين",
      96: "العلق",
      97: "القدر",
      98: "البينة",
      99: "الزلزلة",
      100: "العاديات",
      101: "القارعة",
      102: "التكاثر",
      103: "العصر",
      104: "الهمزة",
      105: "الفيل",
      106: "قريش",
      107: "الماعون",
      108: "الكوثر",
      109: "الكافرون",
      110: "النصر",
      111: "المسد",
      112: "الإخلاص",
      113: "الفلق",
      114: "الناس",
    };
    return surahNames[surahNumber] ?? "";
  }

  Ayah copyWith({
    int? number,
    String? text,
    int? numberInSurah,
    int? surahNumber,
    int? juzNumber,
    int? hizbNumber,
    int? pageNumber,
    String? surahName,
  }) {
    return Ayah(
      number: number ?? this.number,
      text: text ?? this.text,
      numberInSurah: numberInSurah ?? this.numberInSurah,
      surahNumber: surahNumber ?? this.surahNumber,
      juzNumber: juzNumber ?? this.juzNumber,
      hizbNumber: hizbNumber ?? this.hizbNumber,
      pageNumber: pageNumber ?? this.pageNumber,
      surahName: surahName ?? this.surahName,
    );
  }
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

  factory Zikr.fromJson(Map<String, dynamic> json) {
    return Zikr(
      text: json['text'],
      count: json['count'],
      benefit: json['benefit'],
      reference: json['reference'],
      category: json['category'],
    );
  }
}

class PrayerTime {
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;
  final String date;

  PrayerTime({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.date,
  });

  factory PrayerTime.fromJson(Map<String, dynamic> json) {
    final timings = json['timings'];
    return PrayerTime(
      fajr: timings['Fajr'],
      sunrise: timings['Sunrise'],
      dhuhr: timings['Dhuhr'],
      asr: timings['Asr'],
      maghrib: timings['Maghrib'],
      isha: timings['Isha'],
      date: json['date']['readable'],
    );
  }
}

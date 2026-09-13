class CityCoords {
  final String name;
  final String country;
  final double lat;
  final double lng;

  const CityCoords({
    required this.name,
    required this.country,
    required this.lat,
    required this.lng,
  });

  // خريطة المدن
  static final Map<String, CityCoords> cities = {
    'Damascus': CityCoords(name: 'دمشق', country: 'سوريا', lat: 33.5138, lng: 36.2765),
    'Aleppo': CityCoords(name: 'حلب', country: 'سوريا', lat: 36.2021, lng: 37.1343),
    'Homs': CityCoords(name: 'حمص', country: 'سوريا', lat: 34.7328, lng: 36.7146),
    'Latakia': CityCoords(name: 'اللاذقية', country: 'سوريا', lat: 35.5177, lng: 35.9174),
    'Hama': CityCoords(name: 'حماة', country: 'سوريا', lat: 35.1317, lng: 36.7576),
    'DeirEzzor': CityCoords(name: 'دير الزور', country: 'سوريا', lat: 35.3356, lng: 40.1405),
    'Raqqa': CityCoords(name: 'الرقة', country: 'سوريا', lat: 35.9598, lng: 39.0234),
    'AlHasakah': CityCoords(name: 'الحسكة', country: 'سوريا', lat: 36.4812, lng: 40.5781),
    'Tartus': CityCoords(name: 'طرطوس', country: 'سوريا', lat: 34.8826, lng: 35.8878),
    'Daraa': CityCoords(name: 'درعا', country: 'سوريا', lat: 32.9869, lng: 36.0984),
    'Sweida': CityCoords(name: 'السويداء', country: 'سوريا', lat: 32.7099, lng: 36.5687),
    'Quneitra': CityCoords(name: 'القنيطرة', country: 'سوريا', lat: 33.1254, lng: 35.8252),
    'Riyadh': CityCoords(name: 'الرياض', country: 'السعودية', lat: 24.7136, lng: 46.6753),
    'Jeddah': CityCoords(name: 'جدة', country: 'السعودية', lat: 21.2854, lng: 39.2376),
    'Makkah': CityCoords(name: 'مكة المكرمة', country: 'السعودية', lat: 21.3891, lng: 39.8579),
    'Medina': CityCoords(name: 'المدينة المنورة', country: 'السعودية', lat: 24.5247, lng: 39.5692),
    'Dammam': CityCoords(name: 'الدمام', country: 'السعودية', lat: 26.4207, lng: 50.0888),
    'Abha': CityCoords(name: 'أبها', country: 'السعودية', lat: 18.2465, lng: 42.6575),
    'Tabuk': CityCoords(name: 'تبوك', country: 'السعودية', lat: 28.3998, lng: 36.5705),
    'Cairo': CityCoords(name: 'القاهرة', country: 'مصر', lat: 30.0444, lng: 31.2357),
    'Alexandria': CityCoords(name: 'الإسكندرية', country: 'مصر', lat: 31.2001, lng: 29.9187),
    'Giza': CityCoords(name: 'الجيزة', country: 'مصر', lat: 30.0131, lng: 31.2089),
    'Luxor': CityCoords(name: 'الأقصر', country: 'مصر', lat: 25.6872, lng: 32.6396),
    'Aswan': CityCoords(name: 'أسوان', country: 'مصر', lat: 24.0869, lng: 32.8998),
    'Mansoura': CityCoords(name: 'المنصورة', country: 'مصر', lat: 31.0407, lng: 31.3787),
    'Tanta': CityCoords(name: 'طنطا', country: 'مصر', lat: 30.7865, lng: 30.9986),
    'Zagazig': CityCoords(name: 'الزقازيق', country: 'مصر', lat: 30.5876, lng: 31.5020),
    'Suez': CityCoords(name: 'السويس', country: 'مصر', lat: 29.9668, lng: 32.5498),
    'PortSaid': CityCoords(name: 'بورسعيد', country: 'مصر', lat: 31.2653, lng: 32.3019),
    'Amman': CityCoords(name: 'عمّان', country: 'الأردن', lat: 31.9454, lng: 35.9284),
    'Zarqa': CityCoords(name: 'الزرقاء', country: 'الأردن', lat: 32.0625, lng: 36.0940),
    'Irbid': CityCoords(name: 'إربد', country: 'الأردن', lat: 32.5556, lng: 35.8464),
    'Aqaba': CityCoords(name: 'العقبة', country: 'الأردن', lat: 29.5319, lng: 35.0068),
    'Baghdad': CityCoords(name: 'بغداد', country: 'العراق', lat: 33.3152, lng: 44.3661),
    'Basra': CityCoords(name: 'البصرة', country: 'العراق', lat: 30.5332, lng: 47.7923),
    'Mosul': CityCoords(name: 'الموصل', country: 'العراق', lat: 36.3354, lng: 43.1288),
    'Najaf': CityCoords(name: 'النجف', country: 'العراق', lat: 31.9961, lng: 44.3253),
    'Karbala': CityCoords(name: 'كربلاء', country: 'العراق', lat: 32.4659, lng: 44.0238),
    'Erbil': CityCoords(name: 'أربيل', country: 'العراق', lat: 36.1925, lng: 44.0094),
    'Beirut': CityCoords(name: 'بيروت', country: 'لبنان', lat: 33.8886, lng: 35.4955),
    'Tripoli': CityCoords(name: 'طرابلس', country: 'لبنان', lat: 34.4367, lng: 35.8497),
    'Sidon': CityCoords(name: 'صيدا', country: 'لبنان', lat: 33.5602, lng: 35.3707),
    'Tunis': CityCoords(name: 'تونس', country: 'تونس', lat: 36.8065, lng: 10.1815),
    'Sfax': CityCoords(name: 'صفاقس', country: 'تونس', lat: 34.7396, lng: 10.5900),
    'Sousse': CityCoords(name: 'سوسة', country: 'تونس', lat: 35.8254, lng: 10.6410),
    'Kairouan': CityCoords(name: 'القيروان', country: 'تونس', lat: 35.6741, lng: 10.1009),
    'Algiers': CityCoords(name: 'الجزائر', country: 'الجزائر', lat: 36.7538, lng: 3.0588),
    'Oran': CityCoords(name: 'وهران', country: 'الجزائر', lat: 35.6969, lng: -0.6332),
    'Constantine': CityCoords(name: 'قسنطينة', country: 'الجزائر', lat: 36.3650, lng: 6.6132),
    'Annaba': CityCoords(name: 'عنابة', country: 'الجزائر', lat: 36.9005, lng: 7.4315),
    'Casablanca': CityCoords(name: 'الدار البيضاء', country: 'المغرب', lat: 33.5731, lng: -7.5898),
    'Rabat': CityCoords(name: 'الرباط', country: 'المغرب', lat: 34.0209, lng: -6.8416),
    'Marrakech': CityCoords(name: 'مراكش', country: 'المغرب', lat: 31.6295, lng: -7.9811),
    'Fez': CityCoords(name: 'فاس', country: 'المغرب', lat: 34.0181, lng: -5.0078),
    'Tangier': CityCoords(name: 'طنجة', country: 'المغرب', lat: 35.7595, lng: -5.8340),
    'Meknes': CityCoords(name: 'مكناس', country: 'المغرب', lat: 33.8938, lng: -5.5473),
    'Kuwait': CityCoords(name: 'الكويت', country: 'الكويت', lat: 29.3759, lng: 47.9774),
    'Ahmedabad': CityCoords(name: 'أحمد أباد', country: 'الهند', lat: 23.0225, lng: 72.5714),
    'Mumbai': CityCoords(name: 'مومباي', country: 'الهند', lat: 19.0760, lng: 72.8777),
    'Delhi': CityCoords(name: 'دلهي', country: 'الهند', lat: 28.7041, lng: 77.1025),
    'Kolkata': CityCoords(name: 'كالكوتا', country: 'الهند', lat: 22.5726, lng: 88.3639),
    'Chennai': CityCoords(name: 'تشيناي', country: 'الهند', lat: 13.0827, lng: 80.2707),
    'Bangalore': CityCoords(name: 'بنغالور', country: 'الهند', lat: 12.9716, lng: 77.5946),
    'Hyderabad': CityCoords(name: 'حيدر أباد', country: 'الهند', lat: 17.3850, lng: 78.4867),
    'Dubai': CityCoords(name: 'دبي', country: 'الإمارات', lat: 25.2048, lng: 55.2708),
    'AbuDhabi': CityCoords(name: 'أبوظبي', country: 'الإمارات', lat: 24.4539, lng: 54.3773),
    'Sharjah': CityCoords(name: 'الشارقة', country: 'الإمارات', lat: 25.3463, lng: 55.4209),
    'AlAin': CityCoords(name: 'العين', country: 'الإمارات', lat: 24.2075, lng: 55.7447),
    'Doha': CityCoords(name: 'الدوحة', country: 'قطر', lat: 25.2854, lng: 51.5310),
    'Manama': CityCoords(name: 'المنامة', country: 'البحرين', lat: 26.2285, lng: 50.5860),
    'Muscat': CityCoords(name: 'مسقط', country: 'عمان', lat: 23.5880, lng: 58.3829),
    'Salalah': CityCoords(name: 'صلالة', country: 'عمان', lat: 17.0156, lng: 54.0924),
    'Kabul': CityCoords(name: 'كابل', country: 'أفغانستان', lat: 34.5553, lng: 69.2075),
    'Kandahar': CityCoords(name: 'قندهار', country: 'أفغانستان', lat: 31.6089, lng: 65.7372),
    'Herat': CityCoords(name: 'هرات', country: 'أفغانستان', lat: 34.3414, lng: 62.2040),
    'Tehran': CityCoords(name: 'طهران', country: 'إيران', lat: 35.6892, lng: 51.3890),
    'Mashhad': CityCoords(name: 'مشهد', country: 'إيران', lat: 36.2605, lng: 59.6168),
    'Isfahan': CityCoords(name: 'أصفهان', country: 'إيران', lat: 32.6546, lng: 51.6680),
    'Shiraz': CityCoords(name: 'شيراز', country: 'إيران', lat: 29.5918, lng: 52.5837),
    'Tabriz': CityCoords(name: 'تبريز', country: 'إيران', lat: 38.0962, lng: 46.2739),
    'Karaj': CityCoords(name: 'كرج', country: 'إيران', lat: 35.7324, lng: 51.0096),
    'Istanbul': CityCoords(name: 'إسطنبول', country: 'تركيا', lat: 41.0082, lng: 28.9784),
    'Ankara': CityCoords(name: 'أنقرة', country: 'تركيا', lat: 39.9334, lng: 32.8597),
    'Izmir': CityCoords(name: 'إزمير', country: 'تركيا', lat: 38.4237, lng: 27.1428),
    'Bursa': CityCoords(name: 'بورصة', country: 'تركيا', lat: 40.1826, lng: 29.0665),
    'Antalya': CityCoords(name: 'أنطاليا', country: 'تركيا', lat: 36.8969, lng: 30.7133),
    'Konya': CityCoords(name: 'قونية', country: 'تركيا', lat: 37.8746, lng: 32.4932),
    'Gaza': CityCoords(name: 'غزة', country: 'فلسطين', lat: 31.3543, lng: 34.3088),
    'Ramallah': CityCoords(name: 'رام الله', country: 'فلسطين', lat: 31.8992, lng: 35.2042),
    'Nablus': CityCoords(name: 'نابلس', country: 'فلسطين', lat: 32.2211, lng: 35.2544),
    'Hebron': CityCoords(name: 'الخليل', country: 'فلسطين', lat: 31.5326, lng: 35.0998),
    'Bethlehem': CityCoords(name: 'بيت لحم', country: 'فلسطين', lat: 31.7054, lng: 35.2024),
    'Jenin': CityCoords(name: 'جنين', country: 'فلسطين', lat: 32.4634, lng: 35.3015),
    'KhanYunis': CityCoords(name: 'خان يونس', country: 'فلسطين', lat: 31.3463, lng: 34.3346),
    'London': CityCoords(name: 'لندن', country: 'المملكة المتحدة', lat: 51.5074, lng: -0.1278),
    'Birmingham': CityCoords(name: 'برمنغهام', country: 'المملكة المتحدة', lat: 52.4862, lng: -1.8904),
    'Manchester': CityCoords(name: 'مانشستر', country: 'المملكة المتحدة', lat: 53.4808, lng: -2.2426),
    'Liverpool': CityCoords(name: 'ليفربول', country: 'المملكة المتحدة', lat: 53.4084, lng: -2.9916),
    'Paris': CityCoords(name: 'باريس', country: 'فرنسا', lat: 48.8566, lng: 2.3522),
    'Marseille': CityCoords(name: 'Марсель', country: 'فرنسا', lat: 43.2965, lng: 5.3698),
    'Lyon': CityCoords(name: 'ليون', country: 'فرنسا', lat: 45.7640, lng: 4.8357),
    'Berlin': CityCoords(name: 'برلين', country: 'ألمانيا', lat: 52.5200, lng: 13.4050),
    'Munich': CityCoords(name: 'ميونخ', country: 'ألمانيا', lat: 48.1351, lng: 11.5820),
    'Frankfurt': CityCoords(name: 'فرانكفورت', country: 'ألمانيا', lat: 50.1109, lng: 8.6821),
    'Hamburg': CityCoords(name: 'هامبورغ', country: 'ألمانيا', lat: 53.5511, lng: 9.9937),
    'Brussels': CityCoords(name: 'بروكسل', country: 'بلجيكا', lat: 50.8503, lng: 4.3517),
    'Vienna': CityCoords(name: 'فيينا', country: 'النمسا', lat: 48.2082, lng: 16.3738),
    'Rome': CityCoords(name: 'روما', country: 'إيطاليا', lat: 41.9028, lng: 12.4964),
    'Milan': CityCoords(name: 'ميلانو', country: 'إيطاليا', lat: 45.4642, lng: 9.1900),
    'Madrid': CityCoords(name: 'مدريد', country: 'إسبانيا', lat: 40.4168, lng: -3.7038),
    'Barcelona': CityCoords(name: 'برشلونة', country: 'إسبانيا', lat: 41.3874, lng: 2.1686),
    'Lisbon': CityCoords(name: 'لشبونة', country: 'البرتغال', lat: 38.7223, lng: -9.1393),
    'Amsterdam': CityCoords(name: 'أمستردام', country: 'هولندا', lat: 52.3676, lng: 4.9041),
    'Stockholm': CityCoords(name: 'ستوكهولم', country: 'السويد', lat: 59.3293, lng: 18.0686),
    'Oslo': CityCoords(name: 'أوسلو', country: 'النرويج', lat: 59.9139, lng: 10.7522),
    'Copenhagen': CityCoords(name: 'كوبنهاغن', country: 'الدنمارك', lat: 55.6761, lng: 12.5683),
    'Helsinki': CityCoords(name: 'هلسنكي', country: 'فنلندا', lat: 60.1699, lng: 24.9384),
    'Athens': CityCoords(name: 'أثينا', country: 'اليونان', lat: 37.9838, lng: 23.7275),
    'Prague': CityCoords(name: 'براغ', country: 'التشيك', lat: 50.0755, lng: 14.4378),
    'Warsaw': CityCoords(name: 'وارسو', country: 'بولندا', lat: 52.2297, lng: 21.0122),
    'Budapest': CityCoords(name: 'بودابست', country: 'المجر', lat: 47.4979, lng: 19.0402),
    'Bucharest': CityCoords(name: 'بوخارست', country: 'رومانيا', lat: 44.4268, lng: 26.1025),
    'Moscow': CityCoords(name: 'موسكو', country: 'روسيا', lat: 55.7558, lng: 37.6173),
    'SaintPetersburg': CityCoords(name: 'سان بطرسبورغ', country: 'روسيا', lat: 59.9311, lng: 30.3609),
    'Kiev': CityCoords(name: 'كييف', country: 'أوكرانيا', lat: 50.4501, lng: 30.5234),
    'NewYork': CityCoords(name: 'نيويورك', country: 'الولايات المتحدة', lat: 40.7128, lng: -74.0060),
    'LosAngeles': CityCoords(name: 'لوس أنجلوس', country: 'الولايات المتحدة', lat: 34.0522, lng: -118.2437),
    'Chicago': CityCoords(name: 'شيكاغو', country: 'الولايات المتحدة', lat: 41.8781, lng: -87.6298),
    'Houston': CityCoords(name: 'هيوستن', country: 'الولايات المتحدة', lat: 29.7604, lng: -95.3698),
    'Toronto': CityCoords(name: 'تورنتو', country: 'كندا', lat: 43.6532, lng: -79.3832),
    'Vancouver': CityCoords(name: 'فانكوفر', country: 'كندا', lat: 49.2827, lng: -123.1207),
    'Montreal': CityCoords(name: 'مونتريال', country: 'كندا', lat: 45.5017, lng: -73.5673),
    'Ottawa': CityCoords(name: 'أوتاوا', country: 'كندا', lat: 45.4215, lng: -75.6972),
    'Sydney': CityCoords(name: 'سيدني', country: 'أستراليا', lat: -33.8688, lng: 151.2093),
    'Melbourne': CityCoords(name: 'ملبورن', country: 'أستراليا', lat: -37.8136, lng: 144.9631),
    'Brisbane': CityCoords(name: 'بريسبان', country: 'أستراليا', lat: -27.4698, lng: 153.0251),
    'Perth': CityCoords(name: 'بيرث', country: 'أستراليا', lat: -31.9505, lng: 115.8605),
    'Auckland': CityCoords(name: 'أوكلاند', country: 'نيوزيلندا', lat: -36.8509, lng: 174.7645),
    'Wellington': CityCoords(name: 'ولينغتون', country: 'نيوزيلندا', lat: -41.2865, lng: 174.7762),
    'Tokyo': CityCoords(name: 'طوكيو', country: 'اليابان', lat: 35.6762, lng: 139.6503),
    'Osaka': CityCoords(name: 'أوساكا', country: 'اليابان', lat: 34.6937, lng: 135.5023),
    'Kyoto': CityCoords(name: 'كيوتو', country: 'اليابان', lat: 35.0116, lng: 135.7681),
    'Seoul': CityCoords(name: 'سيول', country: 'كوريا الجنوبية', lat: 37.5665, lng: 126.9780),
    'Busan': CityCoords(name: 'بوسان', country: 'كوريا الجنوبية', lat: 35.1796, lng: 129.0756),
    'Beijing': CityCoords(name: 'بكين', country: 'الصين', lat: 39.9042, lng: 116.4074),
    'Shanghai': CityCoords(name: 'شانغهاي', country: 'الصين', lat: 31.2304, lng: 121.4737),
    'Guangzhou': CityCoords(name: 'قوانغتشو', country: 'الصين', lat: 23.1291, lng: 113.2644),
    'Shenzhen': CityCoords(name: 'شنتشن', country: 'الصين', lat: 22.5431, lng: 114.0579),
    'HongKong': CityCoords(name: 'هونغ كونغ', country: 'هونغ كونغ', lat: 22.3193, lng: 114.1694),
    'Taipei': CityCoords(name: 'تايبيه', country: 'تايوان', lat: 25.0330, lng: 121.5654),
    'Singapore': CityCoords(name: 'سنغافورة', country: 'سنغافورة', lat: 1.3521, lng: 103.8198),
    'KualaLumpur': CityCoords(name: 'كوالالمبور', country: 'ماليزيا', lat: 3.1390, lng: 101.6869),
    'Jakarta': CityCoords(name: 'جاكارتا', country: 'إندونيسيا', lat: -6.2088, lng: 106.8456),
    'Bali': CityCoords(name: 'بالي', country: 'إندونيسيا', lat: -8.3405, lng: 115.0920),
    'Surabaya': CityCoords(name: 'سورابايا', country: 'إندونيسيا', lat: -7.2575, lng: 112.7521),
    'Bangkok': CityCoords(name: 'بانكوك', country: 'تايلاند', lat: 13.7563, lng: 100.5018),
    'Phuket': CityCoords(name: 'بوكيت', country: 'تايلاند', lat: 7.8804, lng: 98.3923),
    'ChiangMai': CityCoords(name: 'شيانغ ماي', country: 'تايلاند', lat: 18.7883, lng: 98.9853),
    'Hanoi': CityCoords(name: 'هانوي', country: 'فيتنام', lat: 21.0285, lng: 105.8542),
    'HoChiMinh': CityCoords(name: 'هوشي منه', country: 'فيتنام', lat: 10.8231, lng: 106.6297),
    'Manila': CityCoords(name: 'مانيلا', country: 'الفلبين', lat: 14.5995, lng: 120.9842),
    'Cebu': CityCoords(name: 'سيبو', country: 'الفلبين', lat: 10.3157, lng: 123.8854),
  };

  // طرق الحساب
  static const Map<int, String> calculationMethods = {
    4: 'المملكة العربية السعودية (oum al-qura)',
    5: 'مصر (Egyptian)',
    13: 'تركيا (Turkey)',
    16: 'أمريكا الشمالية (North America)',
    2: 'كراتشي (Karachi)',
    3: 'رابطة العالم الإسلامي (Muslim World League)',
  };

  // دالة للحصول على طريقة الحساب
  static int getCalculationMethod(String country, {int? userChoice}) {
    if (userChoice != null) {
      return userChoice;
    }

    // طريقة افتراضية حسب الدولة
    switch (country) {
      case 'السعودية':
        return 4;
      case 'مصر':
        return 5;
      case 'تركيا':
        return 13;
      case 'الولايات المتحدة':
      case 'كندا':
        return 16;
      case 'باكستان':
      case 'الهند':
        return 2;
      default:
        return 3;
    }
  }
}


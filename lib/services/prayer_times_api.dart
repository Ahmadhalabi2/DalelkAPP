import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class PrayerTimesApi {
  static Future<PrayerTime> getPrayerTimes(double lat, double lng, int method) async {
    final url = 'https://api.aladhan.com/v1/timings?latitude=$lat&longitude=$lng&method=$method';
    final response = await http.get(Uri.parse(url));
    
    if (response.statusCode == 200) {
      final data = json.decode(utf8.decode(response.bodyBytes));
      return PrayerTime.fromJson(data['data']);
    }
    throw Exception('فشل تحميل مواقيت الصلاة');
  }
}

class CityCoords {
  final double lat;
  final double lng;
  final String name;
  final String country;

  CityCoords({required this.lat, required this.lng, required this.name, required this.country});

  static Map<String, CityCoords> cities = {
    'Damascus': CityCoords(lat: 33.5138, lng: 36.2765, name: 'دمشق', country: 'سوريا'),
    'Aleppo': CityCoords(lat: 36.2021, lng: 37.1343, name: 'حلب', country: 'سوريا'),
    'Istanbul': CityCoords(lat: 41.0082, lng: 28.9784, name: 'اسطنبول', country: 'تركيا'),
    'Berlin': CityCoords(lat: 52.5200, lng: 13.4050, name: 'برلين', country: 'ألمانيا'),
    'Makkah': CityCoords(lat: 21.3891, lng: 39.8579, name: 'مكة المكرمة', country: 'السعودية'),
    'Madinah': CityCoords(lat: 24.5247, lng: 39.5692, name: 'المدينة المنورة', country: 'السعودية'),
    'Riyadh': CityCoords(lat: 24.7136, lng: 46.6753, name: 'الرياض', country: 'السعودية'),
    'Dubai': CityCoords(lat: 25.2048, lng: 55.2708, name: 'دبي', country: 'الإمارات'),
    'Cairo': CityCoords(lat: 30.0444, lng: 31.2357, name: 'القاهرة', country: 'مصر'),
    'Amman': CityCoords(lat: 31.9454, lng: 35.9284, name: 'عمّان', country: 'الأردن'),
    'Beirut': CityCoords(lat: 33.8938, lng: 35.5018, name: 'بيروت', country: 'لبنان'),
    'Jerusalem': CityCoords(lat: 31.7683, lng: 35.2137, name: 'القدس', country: 'فلسطين'),
  };

  // Method 4 = Saudi (ISNA), Method 5 = Egyptian
  static int getCalculationMethod(String country, {int? userChoice}) {
    // If user manually selected a method, use it
    if (userChoice != null) {
      return userChoice;
    }
    
    switch (country) {
      case 'السعودية': return 4; // Saudi
      case 'مصر': case 'سوريا': case 'لبنان': case 'الأردن': return 5; // Egyptian
      case 'الإمارات': return 16; // Dubai
      case 'تركيا': return 13;
      default: return 3; // Default
    }
  }
  
  // Available calculation methods
  static Map<int, String> calculationMethods = {
    3: 'رابطة العالم الإسلامي',
    2: 'جامعة العلوم الإسلامية - كراتشي',
    4: 'طريقة أم القرى - السعودية',
    5: 'الهيئة العامة المصرية',
    13: 'رئاسة الشؤون الدينية التركية',
    16: 'المجلس الإسلامي لأمريكا',
    90: 'طريقة أم القرى - السعودية (محدثة)',
  };
}

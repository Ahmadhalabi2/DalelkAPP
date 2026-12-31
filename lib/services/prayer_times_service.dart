import 'package:adhan/adhan.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مواقيت يوم واحد بالتوقيت المحلي للجهاز.
class DailyPrayers {
  final DateTime fajr, sunrise, dhuhr, asr, maghrib, isha;
  const DailyPrayers({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  /// الصلوات الخمس بالترتيب (بدون الشروق).
  Map<String, DateTime> get five => {
        'الفجر': fajr,
        'الظهر': dhuhr,
        'العصر': asr,
        'المغرب': maghrib,
        'العشاء': isha,
      };

  /// الخمس مع الشروق، بترتيب اليوم.
  Map<String, DateTime> get all => {
        'الفجر': fajr,
        'الشروق': sunrise,
        'الظهر': dhuhr,
        'العصر': asr,
        'المغرب': maghrib,
        'العشاء': isha,
      };

  /// اسم الصلاة التي دخل وقتها. العشاء تمتد حتى فجر اليوم التالي.
  String currentAt(DateTime now) {
    var current = 'العشاء';
    five.forEach((name, time) {
      if (!now.isBefore(time)) current = name;
    });
    return current;
  }
}

class SavedLocation {
  final double lat, lng;
  final String countryCode;
  final String city;
  const SavedLocation(this.lat, this.lng, this.countryCode, [this.city = '']);
}

/// حساب المواقيت محلياً، فتعمل بدون إنترنت وتختلف بدقة من يوم لآخر.
class PrayerTimesService {
  static const _latKey = 'prayer_lat';
  static const _lngKey = 'prayer_lng';
  static const _countryKey = 'prayer_country_code';
  static const _cityKey = 'prayer_city';

  static CalculationMethod methodFor(String countryCode) =>
      switch (countryCode.toUpperCase()) {
        'SA' => CalculationMethod.umm_al_qura,
        'EG' => CalculationMethod.egyptian,
        'TR' => CalculationMethod.turkey,
        'AE' => CalculationMethod.dubai,
        'KW' => CalculationMethod.kuwait,
        'QA' => CalculationMethod.qatar,
        'PK' || 'IN' || 'BD' || 'AF' => CalculationMethod.karachi,
        'US' || 'CA' => CalculationMethod.north_america,
        'SG' || 'MY' || 'ID' => CalculationMethod.singapore,
        'IR' => CalculationMethod.tehran,
        _ => CalculationMethod.muslim_world_league,
      };

  static DailyPrayers calculate(SavedLocation loc, DateTime day,
      {Duration? utcOffset}) {
    final coords = Coordinates(loc.lat, loc.lng);
    final date = DateComponents(day.year, day.month, day.day);
    final params = methodFor(loc.countryCode).getParameters();
    final t = utcOffset == null
        ? PrayerTimes(coords, date, params)
        : PrayerTimes.utcOffset(coords, date, params, utcOffset);
    return DailyPrayers(
      fajr: t.fajr,
      sunrise: t.sunrise,
      dhuhr: t.dhuhr,
      asr: t.asr,
      maghrib: t.maghrib,
      isha: t.isha,
    );
  }

  static Future<void> saveLocation(SavedLocation loc) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_latKey, loc.lat);
    await prefs.setDouble(_lngKey, loc.lng);
    await prefs.setString(_countryKey, loc.countryCode);
    await prefs.setString(_cityKey, loc.city);
  }

  static Future<SavedLocation?> savedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(_latKey);
    final lng = prefs.getDouble(_lngKey);
    if (lat == null || lng == null) return null;
    return SavedLocation(lat, lng, prefs.getString(_countryKey) ?? '',
        prefs.getString(_cityKey) ?? '');
  }

  /// الصلاة القادمة، من اليوم أو فجر الغد.
  static MapEntry<String, DateTime> next(SavedLocation loc, DateTime now) {
    for (final p in calculate(loc, now).five.entries) {
      if (p.value.isAfter(now)) return p;
    }
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return MapEntry('الفجر', calculate(loc, tomorrow).fajr);
  }
}


import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'prayer_times_service.dart';

/// سبب مفهوم للمستخدم عند تعذّر تحديد الموقع.
class LocationFailure implements Exception {
  final String message;
  final bool needsSettings;
  const LocationFailure(this.message, {this.needsSettings = false});
}

class LocationService {
  static Future<bool> get allowed async =>
      switch (await Geolocator.checkPermission()) {
        LocationPermission.always || LocationPermission.whileInUse => true,
        _ => false,
      };

  /// موقع الجهاز الآن، ويطلب الإذن إن لزم. يرمي [LocationFailure] بسبب مفهوم.
  static Future<Position> position() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationFailure('خدمة الموقع مغلقة في جهازك. شغّلها أو اختر مدينتك من القائمة.');
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever) {
      throw const LocationFailure('إذن الموقع مرفوض. فعّله من إعدادات الجهاز أو اختر مدينتك من القائمة.',
          needsSettings: true);
    }
    if (perm == LocationPermission.denied) {
      throw const LocationFailure('لم يُمنح إذن الموقع. يمكنك اختيار مدينتك من القائمة.');
    }

    Position? pos;
    try {
      // دقة المدينة كافية للمواقيت والقبلة، وأسرع بكثير من الدقة العالية
      pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 15)));
    } catch (e) {
      debugPrint('Location failed: $e');
      pos = await Geolocator.getLastKnownPosition();
    }
    if (pos == null) {
      throw const LocationFailure('تعذّر تحديد موقعك الآن. جرّب قرب نافذة أو اختر مدينتك من القائمة.');
    }
    return pos;
  }

  /// يحدد الموقع ويحفظه مع اسم المدينة إن توفّر الإنترنت.
  static Future<SavedLocation> locate() async {
    final pos = await position();
    final previous = await PrayerTimesService.savedLocation();
    var city = '', country = previous?.countryCode ?? '';
    try {
      final place = (await placemarkFromCoordinates(pos.latitude, pos.longitude)
              .timeout(const Duration(seconds: 8)))
          .firstOrNull;
      city = [place?.locality, place?.subAdministrativeArea, place?.administrativeArea]
          .firstWhere((c) => c != null && c.isNotEmpty, orElse: () => '')!;
      country = place?.isoCountryCode ?? country;
    } catch (e) {
      debugPrint('Geocoding failed: $e'); // بلا إنترنت: تبقى الإحداثيات كافية
    }
    final loc = SavedLocation(pos.latitude, pos.longitude, country, city);
    await PrayerTimesService.saveLocation(loc);
    return loc;
  }
}

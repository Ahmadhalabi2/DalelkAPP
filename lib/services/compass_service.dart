import 'package:flutter/services.dart';

class CompassReading {
  /// من الشمال الحقيقي، بالدرجات.
  final double heading;

  /// 0 غير موثوقة، 1 ضعيفة، 2 متوسطة، 3 عالية.
  final int accuracy;

  /// شدة المجال المغناطيسي (µT). مجال الأرض بين 25 و65.
  final double field;
  const CompassReading(this.heading, this.accuracy, this.field);

  /// معدن أو مغناطيس قريب (غطاء مغناطيسي، سيارة، طاولة حديد).
  bool get disturbed => field > 0 && (field < 20 || field > 75);
  bool get reliable => accuracy >= 2 && !disturbed;

  factory CompassReading.of(dynamic e) {
    final v = (e as List).cast<double>();
    return CompassReading(v[0], v[1].round(), v[2]);
  }
}

/// بوصلة مكتوبة في Compass.kt.
Stream<CompassReading> compassAt(double lat, double lng) =>
    const EventChannel('dalelk/compass')
        .receiveBroadcastStream([lat, lng])
        .map(CompassReading.of);

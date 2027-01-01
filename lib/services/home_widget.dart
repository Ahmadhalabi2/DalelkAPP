import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'prayer_times_service.dart';

/// ويدجت الشاشة الرئيسية في أندرويد: يعرض ما نرسله له، فيعمل دون فتح التطبيق.
class HomeWidget {
  static const _channel = MethodChannel('dalelk/widget');

  /// أيام تكفيه إن لم يُفتح التطبيق؛ بعدها يطلب تحديث المواقيت.
  static const _days = 45;

  /// الصلوات الخمس لكل يوم على التوالي، ابتداءً من اليوم.
  @visibleForTesting
  static String encode(SavedLocation loc, DateTime now) => jsonEncode({
        'city': loc.city,
        'times': [
          for (var i = 0; i < _days; i++)
            for (final t in PrayerTimesService.calculate(
                    loc, DateTime(now.year, now.month, now.day + i))
                .five
                .values)
              t.millisecondsSinceEpoch,
        ],
      });

  static Future<void> update(SavedLocation loc) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('update', encode(loc, DateTime.now()));
    } catch (e) {
      debugPrint('Widget update failed: $e'); // لا يعطّل التنبيهات
    }
  }
}

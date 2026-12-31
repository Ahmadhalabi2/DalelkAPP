import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewService {
  static const _launchKey   = 'app_launch_count';
  static const _reviewedKey = 'review_requested';
  static const _minLaunches = 3;   // بعد 3 أيام استخدام

  /// يُستدعى عند كل فتح للتطبيق — يطلب التقييم تلقائياً بعد 3 مرات
  static Future<void> checkAndRequestReview() async {
    if (kIsWeb) return;
    try {
      final prefs   = await SharedPreferences.getInstance();
      final reviewed = prefs.getBool(_reviewedKey) ?? false;
      if (reviewed) return;

      // حفظ تاريخ أول تشغيل
      final firstKey = 'first_launch_date';
      final now      = DateTime.now();
      final firstStr = prefs.getString(firstKey);
      if (firstStr == null) {
        await prefs.setString(firstKey, now.toIso8601String());
        return;
      }

      final firstDate = DateTime.parse(firstStr);
      final daysSince = now.difference(firstDate).inDays;

      // زيادة عداد الفتح
      final launches = (prefs.getInt(_launchKey) ?? 0) + 1;
      await prefs.setInt(_launchKey, launches);

      debugPrint('App launches: $launches, days since install: $daysSince');

      // طلب التقييم بعد 3 أيام أو 3 فتحات على الأقل
      if (daysSince >= _minLaunches && launches >= _minLaunches) {
        final inAppReview = InAppReview.instance;
        if (await inAppReview.isAvailable()) {
          await inAppReview.requestReview();
          await prefs.setBool(_reviewedKey, true);
          debugPrint('In-app review requested');
        }
      }
    } catch (e) {
      debugPrint('Review service error: $e');
    }
  }

  /// فتح صفحة التطبيق في المتجر يدوياً
  static Future<void> openStoreListing() async {
    try {
      await InAppReview.instance.openStoreListing(
        appStoreId: '',          // iOS App ID
        microsoftStoreId: '',    // Windows
      );
    } catch (e) {
      debugPrint('Open store error: $e');
    }
  }
}

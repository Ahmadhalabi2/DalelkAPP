import 'package:dalelk/services/notification_service.dart';
import 'package:dalelk/services/prayer_times_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const damascus = SavedLocation(33.5138, 36.2765, 'SY');

  group('المواقيت', () {
    test('دمشق قريبة من القيم المرجعية لرابطة العالم الإسلامي', () {
      // api.aladhan.com method=3
      final p = PrayerTimesService.calculate(damascus, DateTime(2026, 6, 21),
          utcOffset: const Duration(hours: 3));
      void near(DateTime t, int h, int m) => expect(
          (t.hour * 60 + t.minute - h * 60 - m).abs(), lessThanOrEqualTo(2),
          reason: '$t');
      near(p.fajr, 3, 42);
      near(p.dhuhr, 12, 37);
      near(p.asr, 16, 21);
      near(p.maghrib, 19, 48);
      near(p.isha, 21, 25);
    });

    test('العشاء هي الحالية ليلاً وحتى الفجر', () {
      final day = DateTime(2026, 3, 1);
      final p = PrayerTimesService.calculate(damascus, day);
      expect(p.currentAt(p.isha.add(const Duration(minutes: 5))), 'العشاء');
      expect(p.currentAt(p.fajr.subtract(const Duration(minutes: 5))), 'العشاء');
      expect(p.currentAt(p.fajr), 'الفجر');
      expect(p.currentAt(p.asr.add(const Duration(minutes: 1))), 'العصر');
    });

    test('بعد العشاء تكون القادمة فجر الغد', () {
      final p = PrayerTimesService.calculate(damascus, DateTime(2026, 3, 1));
      final n = PrayerTimesService.next(
          damascus, p.isha.add(const Duration(minutes: 1)));
      expect(n.key, 'الفجر');
      expect(n.value.isAfter(p.isha), isTrue);
    });
  });

  group('موعد الإشعار القادم', () {
    setUpAll(tzdata.initializeTimeZones);
    tz.TZDateTime at(int d, int h) =>
        tz.TZDateTime(tz.getLocation('Asia/Riyadh'), 2027, 1, d, h);

    test('يومي', () {
      expect(NotificationService.nextTime(at(4, 5), 6, 0), at(4, 6));
      expect(NotificationService.nextTime(at(4, 7), 6, 0), at(5, 6));
    });

    test('الجمعة: صباح الجمعة نفسه يُحتسب، وبعد الموعد ينتقل للأسبوع التالي', () {
      // 2027-01-01 جمعة
      expect(NotificationService.nextTime(at(1, 6), 8, 0, weekday: 5), at(1, 8));
      expect(NotificationService.nextTime(at(1, 9), 8, 0, weekday: 5), at(8, 8));
    });
  });

  group('الجدولة على أندرويد', () {
    late Map<int, Map> scheduled;

    setUp(() {
      scheduled = {};
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dexterous.com/flutter/local_notifications'),
              (call) async {
        final args = call.arguments;
        if (call.method == 'zonedSchedule') scheduled[args['id']] = args;
        if (call.method == 'cancel') scheduled.remove(args['id']);
        return switch (call.method) {
          'initialize' || 'canScheduleExactNotifications' => true,
          _ => null,
        };
      });
    });

    test('إعدادات المستخدم للجمعة والأذكار محترمة', () async {
      SharedPreferences.setMockInitialValues({
        'notif_morning': false,
        'notif_friday_hour': 10,
        'notif_friday_min': 30,
      });
      await NotificationService.scheduleAzkar();
      expect(scheduled.keys, unorderedEquals([1002, 1003, 2001]));
      expect(scheduled[2001]!['scheduledDateTime'], contains('T10:30'));

      SharedPreferences.setMockInitialValues({'notif_friday': false});
      await NotificationService.scheduleAzkar();
      expect(scheduled.keys, unorderedEquals([1001, 1002, 1003]));
    });

    test('سبعة أيام من الصلوات، بمواقيت تتغير من يوم لآخر', () async {
      SharedPreferences.setMockInitialValues({
        'prayer_lat': damascus.lat,
        'prayer_lng': damascus.lng,
        'prayer_country_code': 'SY',
      });
      await NotificationService.schedulePrayers();
      expect(scheduled.length, inInclusiveRange(30, 35));
      final now = DateTime.now();
      final loc = tz.local;
      for (var d = 1; d < 7; d++) {
        final expected = PrayerTimesService.calculate(
            damascus, DateTime(now.year, now.month, now.day + d)).maghrib;
        final s = scheduled[2040 + d]!['scheduledDateTime'] as String;
        final e = tz.TZDateTime.from(expected, loc);
        expect(s, contains('T${formatTime24(e)}'));
      }
    });

    test('بدون موقع محفوظ لا يُجدول شيء ولا يحدث خطأ', () async {
      SharedPreferences.setMockInitialValues({});
      await NotificationService.schedulePrayers();
      expect(scheduled, isEmpty);
    });
  });
}

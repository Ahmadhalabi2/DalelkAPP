import 'package:dalelk/services/hijri_service.dart';
import 'package:dalelk/services/notification_service.dart';
import 'package:dalelk/services/prayer_times_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => HijriService.offset = 0);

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
          'pendingNotificationRequests' => [
              for (final id in scheduled.keys)
                {'id': id, 'title': '', 'body': '', 'payload': ''},
            ],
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

    const saved = {
      'prayer_lat': 33.5138,
      'prayer_lng': 36.2765,
      'prayer_country_code': 'SY',
    };
    List<String> titles() => [for (final n in scheduled.values) n['title']];

    test('أربعة عشر يوماً من الصلوات، بمواقيت تتغير من يوم لآخر', () async {
      SharedPreferences.setMockInitialValues(saved);
      await NotificationService.schedulePrayers();
      final prayers = scheduled.keys.where((id) => id % 10 < 5);
      expect(prayers.length, inInclusiveRange(65, 70));
      expect(titles().where((t) => t == 'جدّد تنبيهات الصلاة').length, 1);
      final now = DateTime.now();
      for (var d = 1; d < 14; d++) {
        final maghrib = PrayerTimesService.calculate(
            damascus, DateTime(now.year, now.month, now.day + d)).maghrib;
        final e = tz.TZDateTime.from(maghrib, tz.local);
        String two(int n) => '$n'.padLeft(2, '0');
        expect(scheduled[3000 + d * 10 + 3]!['scheduledDateTime'],
            contains('T${two(e.hour)}:${two(e.minute)}'));
      }
    });

    test('إطفاء صلاة يلغي تنبيهاتها، وتُحذف معرّفات الإصدار القديم', () async {
      SharedPreferences.setMockInitialValues(saved);
      await NotificationService.schedulePrayers();
      expect(titles().where((t) => t.contains('الفجر')), isNotEmpty);
      scheduled[2041] = {};
      SharedPreferences.setMockInitialValues({...saved, 'notif_fajr': false});
      await NotificationService.schedulePrayers();
      expect(scheduled.containsKey(2041), isFalse);
      expect(titles().where((t) => t.contains('صلاة الفجر')), isEmpty);
    });

    test('رمضان: إفطار وسحور كل يوم، والزكاة وليالي الوتر ثم العيد', () async {
      SharedPreferences.setMockInitialValues(saved);
      pretendHijri(9, 18);
      await NotificationService.schedulePrayers();
      expect(titles().where((t) => t == 'وقت السحور').length, greaterThan(9));
      expect(titles().where((t) => t == 'حان وقت الإفطار').length, greaterThan(9));
      for (final n in ['٢١', '٢٣', '٢٥', '٢٧', '٢٩']) {
        expect(titles(), contains('الليلة ليلة $n من رمضان'));
      }
      expect(titles(), contains('زكاة الفطر'));
      expect(titles(), contains('عيدكم مبارك'));

      SharedPreferences.setMockInitialValues(
          {...saved, 'notif_suhoor': false, 'notif_season': false});
      await NotificationService.schedulePrayers();
      expect(titles(), isNot(contains('وقت السحور')));
      expect(titles(), isNot(contains('عيدكم مبارك')));
    });

    test('خارج رمضان لا سحور ولا إفطار', () async {
      SharedPreferences.setMockInitialValues(saved);
      pretendHijri(5, 1);
      await NotificationService.schedulePrayers();
      expect(titles(), isNot(contains('وقت السحور')));
      expect(titles(), contains('حان وقت صلاة المغرب'));
    });

    test('كل النصوص بأرقام عربية', () async {
      SharedPreferences.setMockInitialValues(
          {...saved, 'prayer_notification_offset': 10});
      pretendHijri(9, 18);
      await NotificationService.schedulePrayers();
      await NotificationService.scheduleAzkar();
      for (final n in scheduled.values) {
        expect('${n['title']} ${n['body']}', isNot(matches('[0-9]')));
      }
    });

    test('بدون موقع محفوظ لا يُجدول شيء ولا يحدث خطأ', () async {
      SharedPreferences.setMockInitialValues({});
      await NotificationService.schedulePrayers();
      expect(scheduled, isEmpty);
    });
  });

  test('الموسم يتبع التاريخ الهجري', () {
    pretendHijri(9, 5);
    expect(Season.at(DateTime.now()).kind, SeasonKind.ramadan);
    expect(Season.at(DateTime.now()).day, 5);
    pretendHijri(10, 2);
    expect(Season.at(DateTime.now()).kind, SeasonKind.eidFitr);
    pretendHijri(8, 20);
    expect(Season.at(DateTime.now()).kind, SeasonKind.beforeRamadan);
    pretendHijri(4, 1);
    expect(Season.at(DateTime.now()).kind, SeasonKind.none);
  });
}

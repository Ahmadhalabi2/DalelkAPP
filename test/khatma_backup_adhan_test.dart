import 'dart:convert';
import 'dart:io';

import 'package:dalelk/main.dart';
import 'package:dalelk/services/adhan_sound.dart';
import 'package:dalelk/services/backup.dart';
import 'package:dalelk/services/home_widget.dart';
import 'package:dalelk/services/khatma_plan.dart';
import 'package:dalelk/services/notification_service.dart';
import 'package:dalelk/services/prayer_times_service.dart';
import 'package:dalelk/services/quran_api.dart';
import 'package:dalelk/services/reading_progress.dart';
import 'package:dalelk/services/tafsir.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// الإشعارات المجدولة: المعرّف ← محتواه.
  final scheduled = <int, Map>{};
  final dropped = <String>{};

  setUp(() {
    mockPlatform();
    scheduled.clear();
    dropped.clear();
    SharedPreferences.setMockInitialValues({});
    KhatmaPlan.current.value = null;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            (call) async {
      final args = call.arguments;
      switch (call.method) {
        case 'zonedSchedule':
          scheduled[args['id']] = args;
        case 'cancel':
          scheduled.remove(args['id']);
        case 'deleteNotificationChannel':
          dropped.add(args as String);
        case 'initialize' || 'canScheduleExactNotifications':
          return true;
        case 'pendingNotificationRequests':
          return <Map>[];
      }
      return null;
    });
  });
  tearDown(() => KhatmaPlan.current.value = null);

  group('خطة الختمة', () {
    final start = DateTime(2027, 2, 8);
    DateTime day(int i) => DateTime(2027, 2, 8 + i, 9);

    test('٦٠٤ صفحات على ٣٠ يوماً: ٢١ صفحة أول يوم، وينتهي في موعده', () async {
      await KhatmaPlan.start(DateTime(2027, 3, 9), now: start);
      expect(KhatmaPlan.current.value!.daysLeft, 30);
      expect(KhatmaPlan.current.value!.target, 21);
      for (var i = 0; i < 30; i++) {
        final t = KhatmaPlan.current.value!.on(day(i));
        expect(t.left, inInclusiveRange(20, 21), reason: 'يوم $i');
        expect(await KhatmaPlan.reach(t.target, now: day(i)), i == 29);
      }
      expect(KhatmaPlan.current.value, isNull);
      expect((await SharedPreferences.getInstance()).getInt('quran_khatmat'), 1);
    });

    test('ورد اليوم ثابت أثناء القراءة، والفائت يتوزّع على الباقي', () async {
      await KhatmaPlan.start(DateTime(2027, 2, 17), now: start); // عشرة أيام
      expect(KhatmaPlan.current.value!.target, 61);
      await KhatmaPlan.reach(30, now: day(0));
      expect(KhatmaPlan.current.value!.target, 61);
      expect(KhatmaPlan.current.value!.left, 31);
      // غاب حتى اليوم السادس: بقيت خمسة أيام
      final t = KhatmaPlan.current.value!.on(day(5));
      expect(t.target, 30 + ((604 - 30) / 5).ceil());
    });

    test('بعد الموعد يبقى الباقي كله ليوم واحد بلا أخطاء', () async {
      await KhatmaPlan.start(DateTime(2027, 2, 10), now: start);
      final t = KhatmaPlan.current.value!.on(day(20));
      expect(t.overdue, isTrue);
      expect(t.target, 604);
    });

    test('تبقى بعد إغلاق التطبيق، والملف التالف لا يعطّله', () async {
      await KhatmaPlan.start(DateTime(2027, 3, 9), from: 40, now: start);
      final prefs = await SharedPreferences.getInstance();
      KhatmaPlan.current.value = null;
      KhatmaPlan.read(prefs);
      expect(KhatmaPlan.current.value!.reached, 40);
      expect(KhatmaPlan.current.value!.end, DateTime(2027, 3, 9));
      await prefs.setString('khatma_plan', '{"end":5}');
      KhatmaPlan.read(prefs);
      expect(KhatmaPlan.current.value, isNull);
    });

    test('تذكير كل يوم بورده، ولا تذكير اليوم لمن أتمّ', () async {
      Map<int, Map> khatma() =>
          {for (final e in scheduled.entries) if (e.key ~/ 10 == 101) e.key: e.value};
      await KhatmaPlan.start(DateTime.now().add(const Duration(days: 29)));
      SharedPreferences.setMockInitialValues(
          {'notif_khatma_hour': 23, 'notif_khatma_min': 59});
      await NotificationService.scheduleAzkar();
      expect(khatma().keys, containsAll([for (var i = 1011; i <= 1016; i++) i]));
      expect(khatma()[1011]!['body'], startsWith('٢١ صفحة، من ١ إلى ٢١'));
      expect(khatma()[1011]!['payload'], '/quran/page/1');

      await KhatmaPlan.reach(KhatmaPlan.current.value!.target);
      await NotificationService.scheduleAzkar();
      expect(khatma().containsKey(1010), isFalse);
      expect(khatma()[1011]!['payload'], '/quran/page/22');

      await KhatmaPlan.cancel();
      await NotificationService.scheduleAzkar();
      expect(khatma(), isEmpty);
    });
  });

  group('صوت الأذان', () {
    const saved = {
      'prayer_lat': 33.5138,
      'prayer_lng': 36.2765,
      'prayer_country_code': 'SY',
    };
    Map android(int id) => scheduled[id]!['platformSpecifics'] as Map;
    // الغد: الفجر 3010 والظهر 3011
    Future<(Object?, Object?)> sounds(Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues({...saved, ...prefs});
      await NotificationService.schedulePrayers();
      return (android(3010)['sound'], android(3011)['sound']);
    }

    test('كل ملف يطلبه التطبيق موجود، والمنظّف يبقيه', () {
      const raw = 'android/app/src/main/res/raw';
      for (final f in AdhanSound.allFiles) {
        expect(File('$raw/$f.ogg').existsSync(), isTrue, reason: f);
      }
      expect(File('$raw/keep.xml').readAsStringSync(), contains('@raw/adhan_*'));
    });

    test('الافتراضي التكبيرات، والكامل للفجر تسجيله، والهاتف بلا صوت خاص', () async {
      expect(await sounds({}), ('adhan_takbeer_azeez', 'adhan_takbeer_azeez'));
      expect(android(3011)['channelId'], 'adhan_takbeer_azeez');
      expect(await sounds({'adhan_mode': 'full', 'adhan_voice': 'javed'}),
          ('adhan_full_fajr', 'adhan_full_javed'));
      expect(dropped, contains('adhan_takbeer_azeez'));
      expect(await sounds({'adhan_mode': 'phone'}), (null, null));
      expect(android(3011)['channelId'], 'prayer_channel');
    });

    test('التنبيه قبل الصلاة ليس أذاناً', () async {
      expect(await sounds({'adhan_mode': 'full', 'prayer_notification_offset': 10}),
          (null, null));
    });
  });

  test('الويدجت: مواقيت متتالية، أولها فجر اليوم', () {
    final now = DateTime(2027, 1, 1, 15);
    final j = jsonDecode(HomeWidget.encode(damascus, now)) as Map;
    final times = List<int>.from(j['times'] as List);
    expect(j['city'], 'دمشق');
    expect(times.length, 45 * 5);
    expect(times.first,
        PrayerTimesService.calculate(damascus, now).fajr.millisecondsSinceEpoch);
    for (var i = 1; i < times.length; i++) {
      expect(times[i], greaterThan(times[i - 1]));
    }
  });

  group('النسخة الاحتياطية', () {
    const all = {
      'last_quran_page': 128,
      'audio_speed': 1.0,
      'dark_mode': true,
      'prayer_city': 'دمشق',
      'list': ['أ', 'ب'],
    };

    test('تعيد كل شيء بنوعه، وتزيل ما لم يكن فيها', () async {
      SharedPreferences.setMockInitialValues(all);
      final text = await Backup.encode();
      SharedPreferences.setMockInitialValues({'last_quran_page': 3, 'extra': 1});
      await Backup.restore(text);
      final prefs = await SharedPreferences.getInstance();
      expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, all);
      expect(prefs.getDouble('audio_speed'), 1.0);
    });

    test('ملف غريب يُرفض ولا يمسّ المحفوظ', () async {
      SharedPreferences.setMockInitialValues(all);
      for (final bad in [
        '', 'نص', '[]', '{"app":"other","version":1,"data":{}}',
        '{"app":"dalelk","version":1}',
        '{"app":"dalelk","version":1,"data":{"a":{"b":1}}}',
      ]) {
        await expectLater(Backup.restore(bad), throwsA(isA<BackupInvalid>()),
            reason: bad);
      }
      expect((await SharedPreferences.getInstance()).getInt('last_quran_page'), 128);
    });
  });

  test('التفسير: لكل آية سطرها', () async {
    final quran = await QuranApi.load();
    expect(await Tafsir.of(quran, quran.ayah(1, 1)), isNotEmpty);
    final lines = File('assets/tafsir/muyassar.txt').readAsStringSync().split('\n');
    expect(lines.where((l) => l.trim().isNotEmpty).length, 6236);
    expect(await Tafsir.of(quran, quran.ayah(2, 1)), lines[7].replaceAll('↵', '\n'));
    expect(await Tafsir.of(quran, quran.ayah(114, 6)),
        lines[6235].replaceAll('↵', '\n'));
  });

  // في الآخر: ما يُجدول داخل الزمن الوهمي لا يكتمل، فيعلّق ما بعده
  testWidgets('القارئ يقدّم الخطة بالترتيب فقط وبعد مكوث كافٍ', (t) async {
    await KhatmaPlan.start(DateTime.now().add(const Duration(days: 30)));
    final tracker = KhatmaTracker(onFinished: () {});
    int reached() => KhatmaPlan.current.value!.reached;
    Future<void> stay(int page, int seconds) async {
      tracker.open(page);
      await t.pump(Duration(seconds: seconds));
    }

    await stay(1, 9);
    expect(reached(), 1);
    await stay(2, 3); // تصفّح سريع
    expect(reached(), 1);
    await stay(50, 20); // سورة أخرى
    expect(reached(), 1);
    await stay(2, 9);
    expect(reached(), 2);
    tracker.dispose();
  });

  testWidgets('بعد الاستعادة يبدأ التطبيق من المحفوظ الجديد', (t) async {
    await loadFonts();
    const old = {'onboarded': true, 'last_quran_page': 3};
    SharedPreferences.setMockInitialValues(old);
    await startApp();
    await t.pump();
    navigatorKey.currentState!.pushNamed('/settings');
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('الإعدادات'), findsOneWidget);

    await Backup.restore(
        '{"app":"dalelk","version":1,"data":{"onboarded":true,"last_quran_page":128}}');
    final restart = startApp();
    await t.pump();
    await restart;
    await t.pump();
    expect(ReadingProgress.bookmark.value, 128);
    expect(find.text('الإعدادات'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 3));
  });
}

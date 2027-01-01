import 'package:dalelk/screens/azkar_screen.dart';
import 'package:dalelk/screens/city_picker.dart';
import 'package:dalelk/screens/eid_screen.dart';
import 'package:dalelk/screens/home_screen.dart';
import 'package:dalelk/screens/islamic_calendar_screen.dart';
import 'package:dalelk/screens/islamic_quiz_screen.dart';
import 'package:dalelk/screens/masbaha_screen.dart';
import 'package:dalelk/screens/memorize_screen.dart';
import 'package:dalelk/screens/more_screen.dart';
import 'package:dalelk/screens/onboarding_screen.dart';
import 'package:dalelk/screens/prayer_times_screen.dart';
import 'package:dalelk/screens/qibla_screen.dart';
import 'package:dalelk/screens/quran_screen.dart';
import 'package:dalelk/screens/quran_search_screen.dart';
import 'package:dalelk/screens/quran_tracker_screen.dart';
import 'package:dalelk/screens/ramadan_screen.dart';
import 'package:dalelk/screens/reader_screen.dart';
import 'package:dalelk/screens/settings_screen.dart';
import 'package:dalelk/screens/simple_screens.dart';
import 'package:dalelk/services/hijri_service.dart';
import 'package:dalelk/services/khatma_plan.dart';
import 'package:dalelk/services/quran_api.dart';
import 'package:dalelk/widgets/app_shell.dart';
import 'package:dalelk/widgets/khatma_plan_view.dart';
import 'package:dalelk/widgets/tafsir_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
    await QuranApi.load();
  });
  setUp(() {
    mockPlatform();
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => HijriService.offset = 0);

  final latin = RegExp('[0-9]');

  Future<void> check(WidgetTester t, Widget screen) async {
    // عادي نهاري، ثم هاتف صغير ليلي بخط مكبّر
    for (final (mode, size, scale) in const [
      (ThemeMode.light, Size(411, 891), 1.0),
      (ThemeMode.dark, Size(340, 620), 1.3),
    ]) {
      await pumpApp(t, screen, mode: mode, size: size, textScale: scale);
      expect(t.takeException(), isNull, reason: '$mode');
      expect(visibleTexts(t).where(latin.hasMatch), isEmpty,
          reason: 'أرقام غير عربية');
      final lists = find.byType(Scrollable);
      if (lists.evaluate().isNotEmpty) {
        for (var i = 0; i < 6; i++) {
          await t.drag(lists.last, const Offset(0, -500), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 100));
          expect(t.takeException(), isNull, reason: '$mode بعد التمرير');
          expect(visibleTexts(t).where(latin.hasMatch), isEmpty,
              reason: 'أرقام غير عربية بعد التمرير');
        }
      }
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  final screens = <String, Widget Function()>{
    'البداية': () => const OnboardingScreen(),
    'الهيكل': () => const AppShell(),
    'الرئيسية': () => const HomeScreen(),
    'القرآن': () => const QuranScreen(),
    'القارئ': () => const ReaderScreen(page: 50),
    'البحث': () => const QuranSearchScreen(),
    'الصلاة': () => const PrayerTimesScreen(),
    'الأذكار': () => const AzkarScreen(),
    'المزيد': () => const MoreScreen(),
    'المسبحة': () => const MasbahaScreen(),
    'القبلة': () => const QiblaScreen(),
    'الأسماء': () => const AsmaAllahScreen(),
    'التقويم': () => const IslamicCalendarScreen(),
    'الاختبار': () => const IslamicQuizScreen(),
    'الحفظ': () => const MemorizeScreen(),
    'الختمة': () => const QuranTrackerScreen(),
    'الأدعية': () => const DuaaScreen(),
    'رمضان': () => const RamadanScreen(),
    'العيد': () => const EidScreen(),
    'الإعدادات': () => const SettingsScreen(),
    'عن التطبيق': () => const AboutScreen(),
    'راسلنا': () => const ContactScreen(),
  };
  screens.forEach((name, build) {
    testWidgets('$name: تفتح وتُمرَّر بلا أخطاء وبأرقام عربية فقط',
        (t) => check(t, build()));
  });

  testWidgets('المصحف يظهر فعلاً: الفهرس ونص الصفحة', (t) async {
    await pumpApp(t, const QuranScreen());
    expect(visibleTexts(t).any((s) => s.contains('البقرة')), isTrue);
    await pumpApp(t, const ReaderScreen(page: 1));
    final ayah = (await t.runAsync(QuranApi.load))!.ayah(1, 2);
    expect(visibleTexts(t).any((s) => s.contains(ayah.text)), isTrue);
    await t.pump(const Duration(seconds: 4)); // تختفي الأدوات وتبقى الصفحة
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    expect(t.takeException(), isNull);
  });

  testWidgets('أرقام الصفحات عربية، حتى التي يكتبها المستخدم', (t) async {
    await pumpApp(t, const ReaderScreen(page: 50));
    final label = find.text('صفحة ٥٠ من ٦٠٤');
    expect(label, findsOneWidget);
    await t.tap(label);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '293');
    await t.pump();
    expect(find.text('٢٩٣'), findsOneWidget);
    await t.tap(find.text('انتقال'));
    await t.pumpAndSettle();
    expect(find.text('صفحة ٢٩٣ من ٦٠٤'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('خطة الختمة في الرئيسية وشاشتها وورقتها والتفسير', (t) async {
    addTearDown(() => KhatmaPlan.current.value = null);
    SharedPreferences.setMockInitialValues({'adhan_mode': 'full'});
    await KhatmaPlan.start(DateTime.now().add(const Duration(days: 29)), from: 42);
    for (final s in const [
      HomeScreen(), QuranTrackerScreen(), RamadanScreen(), SettingsScreen(),
    ]) {
      await check(t, s);
    }
    final quran = (await t.runAsync(QuranApi.load))!;
    for (final open in <void Function(BuildContext)>[
      editKhatmaPlan,
      (c) => showTafsir(c, quran, quran.ayah(2, 282)),
    ]) {
      await pumpApp(t, Builder(builder: (c) => Scaffold(
          body: TextButton(onPressed: () => open(c), child: const Text('افتح')))),
          size: const Size(340, 620), textScale: 1.3);
      await t.tap(find.text('افتح'));
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(t.takeException(), isNull);
      expect(visibleTexts(t).where(latin.hasMatch), isEmpty);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('اختيار وقت الذكر يحفظه ويشغّل تذكيره المطفأ', (t) async {
    SharedPreferences.setMockInitialValues({'notif_morning': false});
    await pumpApp(t, const SettingsScreen());
    final time = find.text('٦:٠٠ ص');
    await t.scrollUntilVisible(time, 300,
        scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(time);
    await t.pumpAndSettle();
    await t.tap(time);
    await t.pumpAndSettle();
    await t.tap(find.text('م').last);
    await t.pumpAndSettle();
    await t.tap(find.text(MaterialLocalizations.of(
            t.element(find.byType(TimePickerDialog)))
        .okButtonLabel));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('notif_morning_hour'), 18);
    expect(prefs.getBool('notif_morning'), isTrue);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('إتمام الورد يُسجَّل ويمكن التراجع عنه', (t) async {
    addTearDown(() => KhatmaPlan.current.value = null);
    await KhatmaPlan.start(DateTime.now().add(const Duration(days: 29)));
    await pumpApp(t, const QuranTrackerScreen());
    await t.tap(find.text('أتممته'));
    await t.pumpAndSettle();
    expect(find.text('أتممت ورد اليوم'), findsOneWidget);
    await t.tap(find.text('تراجع'));
    await t.pumpAndSettle();
    expect(KhatmaPlan.current.value!.reached, 0);
    expect(find.text('ورد اليوم'), findsOneWidget);
  });

  testWidgets('بلا مدينة محددة', (t) async {
    for (final s in const [
      HomeScreen(), PrayerTimesScreen(), QiblaScreen(), RamadanScreen(),
    ]) {
      await pumpApp(t, s, location: null);
      expect(t.takeException(), isNull);
    }
    await t.pumpWidget(const SizedBox());
  });

  for (final (label, month, day) in const [
    ('أول رمضان', 9, 1), ('آخر رمضان', 9, 29),
    ('عيد الفطر', 10, 1), ('عيد الأضحى', 12, 10),
  ]) {
    testWidgets('الموسم: $label', (t) async {
      pretendHijri(month, day);
      for (final s in const [HomeScreen(), RamadanScreen(), EidScreen()]) {
        await check(t, s);
      }
    });
  }

  testWidgets('منتقي المدينة', (t) async {
    await pumpApp(t, Builder(builder: (c) => Scaffold(
        body: TextButton(onPressed: () => pickCity(c), child: const Text('افتح')))));
    await t.tap(find.text('افتح'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(visibleTexts(t).where(latin.hasMatch), isEmpty);
  });

  testWidgets('المسبحة تحسب كل ضغطة، حتى السريعة وبعد اكتمال الدورة',
      (t) async {
    SharedPreferences.setMockInitialValues({'masbaha_target': 33});
    await pumpApp(t, const MasbahaScreen());
    final state = t.state(find.byType(MasbahaScreen)) as dynamic;
    final button = find.byWidgetPredicate(
        (w) => w is GestureDetector && w.onTap == state.increment);
    expect(button, findsOneWidget);
    for (var i = 0; i < 34; i++) {
      await t.tap(button);
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(state.totalCount, 34);
    expect(state.count, 1);
    final prefs = await SharedPreferences.getInstance();
    final d = DateTime.now();
    expect(prefs.getInt('tasbih_day_${d.year}_${d.month}_${d.day}'), 34);
  });

  testWidgets('إتمام الجزء الثلاثين يزيد عدد الختمات', (t) async {
    SharedPreferences.setMockInitialValues({
      'quran_tracker': '[${List.filled(29, 'true').join(',')},false]',
      'quran_khatmat': 2,
    });
    await pumpApp(t, const QuranTrackerScreen());
    final last = find.text('٣٠');
    await t.ensureVisible(last.last);
    await t.tap(last.last);
    await t.pumpAndSettle();
    expect(find.textContaining('مجموع ختماتك: ٣'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getInt('quran_khatmat'), 3);
  });
}

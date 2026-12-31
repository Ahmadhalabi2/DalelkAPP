import 'dart:io';

import 'package:dalelk/main.dart';
import 'package:dalelk/services/hijri_service.dart';
import 'package:dalelk/services/prayer_state.dart';
import 'package:dalelk/services/prayer_times_service.dart';
import 'package:dalelk/services/quran_audio_service.dart';
import 'package:dalelk/services/quran_api.dart';
import 'package:dalelk/services/reader_settings.dart';
import 'package:dalelk/services/theme_service.dart';
import 'package:dalelk/widgets/mushaf_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const damascus = SavedLocation(33.5138, 36.2765, 'SY', 'دمشق');

/// بالخطوط الحقيقية، لأن خط الاختبار الافتراضي أعرض ويعطي overflow وهمياً.
Future<void> loadFonts() async {
  Future<void> load(String family, List<File> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }

  File asset(String n) => File('assets/fonts/$n.ttf');
  await load('ReemKufi', [asset('ReemKufi')]);
  await load('PlexArabic',
      [asset('PlexArabic-Regular'), asset('PlexArabic-SemiBold')]);
  await load('Amiri', [asset('Amiri-Regular')]);
  await load('AmiriQuran', [asset('AmiriQuran-Regular')]);
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) await load('MaterialIcons', [icons]);
}

/// قنوات النظام التي لا وجود لها في الاختبار.
void mockPlatform() {
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in [
    'com.ryanheise.just_audio.methods',
    'dalelk/screen',
    'hemanthraj/flutter_compass',
    'flutter.baseflow.com/permissions/methods',
    'dexterous.com/flutter/local_notifications',
  ]) {
    m.setMockMethodCallHandler(MethodChannel(name), (call) async => switch (call.method) {
          'checkPermissionStatus' => 1,
          'initialize' => true,
          'pendingNotificationRequests' => <Map>[],
          _ => null,
        });
  }
  m.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => Directory.systemTemp.path);
}

/// يجعل اليوم هو [day] من [month] الهجري القادم.
void pretendHijri(int month, int day) {
  HijriService.offset = 0;
  final now = DateTime.now();
  final h = HijriService.of(now);
  var d = HijriService.toGregorian(h.year, month, day);
  if (daysBetween(now, d) < 0) d = HijriService.toGregorian(h.year + 1, month, day);
  HijriService.offset = daysBetween(now, d);
}

Future<void> pumpApp(WidgetTester t, Widget home,
    {ThemeMode mode = ThemeMode.light,
    Size size = const Size(411, 891),
    SavedLocation? location = damascus,
    double textScale = 1}) async {
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = size * 2;
  t.view.padding = const FakeViewPadding(top: 56, bottom: 32);
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  final prefs = await SharedPreferences.getInstance();
  // navigatorKey عام، فلولا هذا لبقيت الشاشة السابقة ظاهرة
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeService(mode)),
      ChangeNotifierProvider(create: (_) => ReaderSettings(prefs)),
      ChangeNotifierProvider(create: (_) => PrayerState(location)),
      ChangeNotifierProvider.value(value: QuranAudioService()),
    ],
    child: DalelkApp(home: home),
  ));
  for (var i = 0; i < 6; i++) {
    // المصحف يُقرأ في isolate، ونتيجته لا تصل إلا خارج الزمن الوهمي للاختبار
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await t.pump(const Duration(milliseconds: 200));
  }
}

/// كل نص ظاهر على الشاشة.
Iterable<String> visibleTexts(WidgetTester t) =>
    t.widgetList<RichText>(find.byType(RichText)).map((r) => r.text.toPlainText());

/// كل صفحات المصحف تتسع في هذا المقاس. كل مقاس في ملف ليعملا بالتوازي.
void testAllPagesFit(Size size) {
  testWidgets('كل الصفحات الـ٦٠٤ تتسع في $size بلا قصّ', (t) async {
    await loadFonts();
    final quran = (await t.runAsync(QuranApi.load))!;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    for (var p = 1; p <= QuranApi.totalPages; p++) {
      await t.pumpWidget(MaterialApp(
        home: MushafPage(
            number: p,
            ayahs: quran.page(p),
            colors: ReaderPaper.day.resolve(Brightness.light)),
      ));
      expect(t.takeException(), isNull, reason: 'صفحة $p');
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}

import 'dart:io';

import 'package:dalelk/screens/asma_allah_screen.dart';
import 'package:dalelk/screens/azkar_screen.dart';
import 'package:dalelk/screens/islamic_calendar_screen.dart';
import 'package:dalelk/screens/islamic_quiz_screen.dart';
import 'package:dalelk/screens/masbaha_screen.dart';
import 'package:dalelk/screens/other_screens.dart';
import 'package:dalelk/screens/quran_tracker_screen.dart';
import 'package:dalelk/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> open(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.625;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider(
    create: (_) => ThemeService(),
    child: MaterialApp(theme: ThemeService.lightTheme, home: screen),
  ));
  await t.pump(const Duration(milliseconds: 500));
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    final bytes = File('assets/fonts/$file').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  // بالخطوط الحقيقية، لأن خط الاختبار الافتراضي أعرض ويعطي overflow وهمي
  setUpAll(() async {
    await loadFont('Cairo',
        ['Cairo-Regular.ttf', 'Cairo-SemiBold.ttf', 'Cairo-Bold.ttf']);
    await loadFont('Amiri', ['Amiri-Regular.ttf', 'Amiri-Bold.ttf']);
    await loadFont('AmiriQuran', ['AmiriQuran-Regular.ttf']);
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  const screens = <String, Widget>{
    'الأذكار': AzkarScreen(),
    'المسبحة': MasbahaScreen(),
    'أسماء الله الحسنى': AsmaAllahScreen(),
    'التقويم': IslamicCalendarScreen(),
    'الاختبار': IslamicQuizScreen(),
    'الختمات': QuranTrackerScreen(),
    'الأدعية': DuaaScreen(),
    'من نحن': AboutScreen(),
    'اتصل بنا': ContactScreen(),
  };
  screens.forEach((name, screen) {
    testWidgets('شاشة $name تفتح بدون أخطاء', (t) async {
      await open(t, screen);
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('المسبحة تحسب كل ضغطة، حتى السريعة وبعد اكتمال الدورة',
      (t) async {
    SharedPreferences.setMockInitialValues({'masbaha_target': 33});
    await open(t, const MasbahaScreen());
    final state = t.state(find.byType(MasbahaScreen)) as dynamic;
    final button = find.byWidgetPredicate(
        (w) => w is GestureDetector && w.onTap == state.increment);
    expect(button, findsOneWidget);
    for (var i = 0; i < 34; i++) {
      await t.tap(button, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(state.totalCount, 34);
    expect(state.count, 1);
    final prefs = await SharedPreferences.getInstance();
    final d = DateTime.now();
    expect(prefs.getInt('tasbih_day_${d.year}_${d.month}_${d.day}'), 34);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('خط المصحف يرسم علامات الضبط فوق الحرف وليس كرمز مستقل',
      (t) async {
    double width(String text) => (TextPainter(
          text: TextSpan(
              text: text,
              style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 40)),
          textDirection: TextDirection.rtl,
        )..layout())
            .width;
    // علامة لا يدعمها الخط تظهر كدائرة سوداء تزيد عرض الكلمة
    for (final mark in ['\u06DF', '\u06E0', '\u06E3', '\u06EB', '\u06EC']) {
      expect(width('نو$mark'), closeTo(width('نو'), 4),
          reason: 'U+${mark.codeUnitAt(0).toRadixString(16)}');
    }
  });
}

import 'package:dalelk/screens/qibla_screen.dart';
import 'package:dalelk/services/compass_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
  });

  test('الموثوقية: معايرة ضعيفة أو معدن قريب', () {
    expect(const CompassReading(0, 3, 45).reliable, isTrue);
    expect(const CompassReading(0, 0, 45).reliable, isFalse);
    expect(const CompassReading(0, 3, 120).reliable, isFalse);
  });

  // قبلة دمشق ١٦٥° تقريباً
  for (final (heading, accuracy, text) in const [
    (165.0, 3.0, 'أنت باتجاه القبلة'),
    (165.0, 0.0, 'باتجاه القبلة تقريباً'),
    (75.0, 3.0, 'در يميناً'),
    (255.0, 3.0, 'در يساراً'),
    (355.0, 3.0, 'در يميناً'),
  ]) {
    testWidgets('الهاتف على $heading بدقة $accuracy: $text', (t) async {
      mockPlatform();
      SharedPreferences.setMockInitialValues({});
      t.binding.defaultBinaryMessenger.setMockStreamHandler(
          const EventChannel('dalelk/compass'),
          MockStreamHandler.inline(onListen: (args, sink) {
        expect(args, [damascus.lat, damascus.lng]);
        sink.success(<double>[heading, accuracy, 45]);
      }));
      await pumpApp(t, const QiblaScreen());
      expect(find.textContaining(text), findsOneWidget);
      expect(find.textContaining('تحتاج معايرة'),
          accuracy < 2 ? findsOneWidget : findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  }
}

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../data/cities.dart';
import '../services/location_service.dart';
import '../services/prayer_state.dart';
import '../services/prayer_times_service.dart';
import '../utils/arabic_text.dart';
import '../widgets/kit.dart';

/// يفتح اختيار المدينة ويطبّق النتيجة على التطبيق كله.
Future<void> pickCity(BuildContext context) async {
  final state = context.read<PrayerState>();
  final loc = await showModalBottomSheet<SavedLocation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _CityPicker(),
  );
  if (loc == null) return;
  try {
    await state.setLocation(loc);
  } catch (e) {
    debugPrint('Scheduling failed: $e');
    if (context.mounted) {
      showMessage(context, 'حُفظت المدينة، لكن تعذّرت جدولة التنبيهات');
    }
  }
}

class _CityPicker extends StatefulWidget {
  const _CityPicker();
  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String _query = '';
  bool _locating = false;
  LocationFailure? _failure;

  Future<void> _useGps() async {
    setState(() {
      _locating = true;
      _failure = null;
    });
    try {
      final loc = await LocationService.locate();
      if (mounted) Navigator.pop(context, loc);
    } on LocationFailure catch (e) {
      if (mounted) setState(() => _failure = e);
    } catch (e) {
      debugPrint('Locate failed: $e');
      if (mounted) {
        setState(() => _failure =
            const LocationFailure('تعذّر تحديد موقعك. اختر مدينتك من القائمة.'));
      }
    }
    if (mounted) setState(() => _locating = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final q = arabicQuery(_query);
    final cities = q == null
        ? kCities
        : [for (final c in kCities) if (FoldedText(c.city).contains(q)) c];
    return FractionallySizedBox(
      heightFactor: .88,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(
            onPressed: _locating ? null : _useGps,
            icon: _locating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location_rounded),
            label: Text(_locating ? 'يحدّد موقعك…' : 'استخدم موقعي الحالي'),
          ),
          if (_failure case final f?) ...[
            const SizedBox(height: 10),
            Text(f.message, style: TextStyle(height: 1.6, color: p.accent)),
            if (f.needsSettings)
              const TextButton(
                  onPressed: Geolocator.openAppSettings,
                  child: Text('فتح إعدادات الجهاز')),
          ],
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
                hintText: 'أو ابحث عن مدينتك',
                prefixIcon: Icon(Icons.search_rounded)),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: cities.isEmpty
                ? const MessageView(
                    icon: Icons.location_off_outlined,
                    text: 'المدينة غير موجودة في القائمة.\nاستخدم موقعك الحالي، أو اختر أقرب مدينة.')
                : ListView.builder(
                    itemCount: cities.length,
                    itemBuilder: (_, i) => ListTile(
                      title: Text(cities[i].city),
                      onTap: () => Navigator.pop(context, cities[i]),
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}

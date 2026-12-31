import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/hijri_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_state.dart';
import '../widgets/kit.dart';
import '../widgets/sky_header.dart';
import '../widgets/times_table.dart';
import 'city_picker.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});
  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _prefs = p);
    });
  }

  bool _on(String prayer) =>
      _prefs?.getBool(NotificationService.prayerKeys[prayer]!) ?? true;

  Future<void> _toggle(String prayer) async {
    final on = !_on(prayer);
    await _prefs!.setBool(NotificationService.prayerKeys[prayer]!, on);
    setState(() {});
    if (mounted) {
      showMessage(context,
          on ? 'سيصلك تنبيه صلاة $prayer' : 'أُوقف تنبيه صلاة $prayer');
    }
    await NotificationService.schedulePrayers();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.watch<PrayerState>();
    final today = s.today;
    final next = s.next?.key;
    return AnnotatedRegion(
      value: overlayFor(Brightness.dark),
      child: Scaffold(
        body: ListView(padding: EdgeInsets.zero, children: [
          SkyHeader(
            onPickLocation: () => pickCity(context),
            top: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 18, 0),
              child: Row(children: [
                Expanded(
                  child: Text('${kWeekdays[s.now.weekday - 1]} ${HijriService.of(s.now)}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                if (s.location != null)
                  TextButton.icon(
                    onPressed: () => pickCity(context),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    icon: const Icon(Icons.place_outlined, size: 18),
                    label: Text(s.location!.city.isEmpty
                        ? 'موقعي'
                        : s.location!.city),
                  ),
              ]),
            ),
          ),
          if (today != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TileGroup(children: [
                      for (final e in today.all.entries)
                        ColoredBox(
                          color: e.key == next ? p.tint : Colors.transparent,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(18, 4, 6, 4),
                            child: Row(children: [
                              Expanded(
                                child: Text(e.key,
                                    style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: e.key == next
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: e.key == 'الشروق' ? p.muted : p.ink)),
                              ),
                              Text(formatTime(e.value),
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: e.key == 'الشروق' ? p.muted : p.ink)),
                              const SizedBox(width: 6),
                              if (e.key == 'الشروق')
                                const SizedBox.square(dimension: 48)
                              else
                                IconButton(
                                  tooltip: _on(e.key)
                                      ? 'إيقاف تنبيه ${e.key}'
                                      : 'تشغيل تنبيه ${e.key}',
                                  onPressed: _prefs == null ? null : () => _toggle(e.key),
                                  icon: Icon(
                                      _on(e.key)
                                          ? Icons.notifications_active_outlined
                                          : Icons.notifications_off_outlined,
                                      size: 22,
                                      color: _on(e.key) ? p.primary : p.muted),
                                ),
                            ]),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 12),
                    TileGroup(children: [
                      RowTile(
                        icon: Icons.calendar_view_month_outlined,
                        title: 'مواقيت الشهر',
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                                builder: (_) => const MonthTimesScreen())),
                      ),
                      RowTile(
                        icon: Icons.explore_outlined,
                        title: 'اتجاه القبلة',
                        onTap: () => Navigator.pushNamed(context, '/qibla'),
                      ),
                      RowTile(
                        icon: Icons.tune_rounded,
                        title: 'إعدادات التنبيهات',
                        onTap: () => Navigator.pushNamed(context, '/settings'),
                      ),
                    ]),
                  ]),
            ),
        ]),
      ),
    );
  }
}

class MonthTimesScreen extends StatelessWidget {
  const MonthTimesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<PrayerState>();
    return Scaffold(
      appBar: AppBar(title: const Text('مواقيت الشهر')),
      body: ListView(padding: kPagePadding, children: [
        if (s.location != null)
          TimesTable(
              location: s.location!,
              from: DateTime(s.now.year, s.now.month, s.now.day),
              count: 30),
      ]),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/hijri_service.dart';
import '../services/prayer_state.dart';
import '../services/quran_api.dart';
import '../widgets/kit.dart';
import '../widgets/times_table.dart';
import 'city_picker.dart';

/// رمضان: العدّ التنازلي، متابعة الصيام والتراويح والورد، والإمساكية.
class RamadanScreen extends StatefulWidget {
  const RamadanScreen({super.key});
  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
  static const _habits = [
    ('fast', 'الصيام'),
    ('taraweeh', 'التراويح'),
    ('juz', 'ورد القرآن'),
  ];
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _prefs = p);
    });
  }

  static String _key(int year, int day, String habit) =>
      'ramadan_${year}_${day}_$habit';

  bool _is(int year, int day, String habit) =>
      _prefs?.getBool(_key(year, day, habit)) ?? false;

  void _toggle(int year, int day, String habit) {
    HapticFeedback.selectionClick();
    setState(() =>
        _prefs?.setBool(_key(year, day, habit), !_is(year, day, habit)));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.watch<PrayerState>();
    final year = Season.ramadanYear(s.now);
    final start = HijriService.toGregorian(year, 9, 1);
    final length = HijriService.daysInMonth(year, 9);
    final day = daysBetween(start, s.now) + 1; // ≤ 0 قبل رمضان
    final inRamadan = day >= 1;

    return Scaffold(
      appBar: AppBar(title: Text('رمضان ${ar(year)}')),
      body: ListView(padding: kPagePadding, children: [
        _Hero(s, day: day, start: start),
        if (inRamadan) ...[
          SectionTitle('اليوم ${ar(day)}'),
          TileGroup(children: [
            for (final (key, label) in _habits)
              CheckboxListTile(
                value: _is(year, day, key),
                onChanged: _prefs == null ? null : (_) => _toggle(year, day, key),
                title: Text(label),
                subtitle: key == 'juz'
                    ? Text('الجزء ${ar(day)} لتختم مع نهاية الشهر',
                        style: TextStyle(fontSize: 13, color: p.muted))
                    : null,
                secondary: key == 'juz'
                    ? TextButton(
                        onPressed: () => Navigator.pushNamed(context,
                            '/quran/page/${QuranApi.getJuzStartPage(day)}'),
                        child: const Text('اقرأ'))
                    : null,
                controlAffinity: ListTileControlAffinity.leading,
              ),
            RowTile(
                icon: Icons.event_note_outlined,
                title: 'خطة الختمة',
                subtitle: 'ورد محسوب لكل يوم حتى نهاية الشهر',
                onTap: () => Navigator.pushNamed(context, '/quran-tracker')),
          ]),
          SectionTitle('صيامك',
              trailing: Text(
                  '${ar([for (var d = 1; d <= length; d++) if (_is(year, d, 'fast')) d].length)} من ${ar(length)}',
                  style: TextStyle(color: p.muted))),
          AppCard(
            child: GridView.count(
              crossAxisCount: 6,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var d = 1; d <= length; d++)
                  Opacity(
                    opacity: d > day ? .4 : 1,
                    child: InkResponse(
                      onTap: d > day ? null : () => _toggle(year, d, 'fast'),
                      child: Center(
                          child: StarNumber(d,
                              size: 44, filled: _is(year, d, 'fast'))),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (!inRamadan) ...[
          const SizedBox(height: 12),
          TileGroup(children: [
            RowTile(
                icon: Icons.event_note_outlined,
                title: 'خطة الختمة',
                subtitle: 'ورد محسوب لكل يوم حتى نهاية رمضان',
                onTap: () => Navigator.pushNamed(context, '/quran-tracker')),
          ]),
        ],
        const SectionTitle('أدعية رمضان'),
        const _Dua('عند الإفطار',
            'ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ', 'رواه أبو داود'),
        const SizedBox(height: 10),
        const _Dua('ليلة القدر',
            'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي', 'رواه الترمذي'),
        SectionTitle('الإمساكية',
            trailing: Text(s.location?.city ?? '', style: TextStyle(color: p.muted))),
        if (s.location == null)
          AppCard(
            child: MessageView(
                icon: Icons.place_outlined,
                text: 'حدّد مدينتك لتظهر إمساكيتها.',
                action: 'تحديد المدينة',
                onAction: () => pickCity(context)),
          )
        else ...[
          TimesTable(
              location: s.location!, from: start, count: length, ramadan: true),
          const SizedBox(height: 10),
          Text(
              'بداية الشهر حسب التقويم الحسابي. إن اختلفت رؤية الهلال في بلدك عدّلها من الإعدادات، فتتعدّل معها الإمساكية والتنبيهات.',
              style: TextStyle(fontSize: 13, height: 1.8, color: p.muted)),
        ],
      ]),
    );
  }
}

class _Hero extends StatelessWidget {
  final PrayerState s;
  final int day;
  final DateTime start;
  const _Hero(this.s, {required this.day, required this.start});

  @override
  Widget build(BuildContext context) {
    final t = s.today;
    final String label, value, note;
    if (day < 1) {
      label = 'بقي على رمضان';
      value = days(1 - day);
      note = 'أول أيامه ${kWeekdays[start.weekday - 1]} ${formatDate(start)}';
    } else if (t == null) {
      label = 'رمضان مبارك';
      value = 'اليوم ${ar(day)}';
      note = 'حدّد مدينتك ليظهر وقت الإفطار والإمساك';
    } else if (s.now.isBefore(t.fajr)) {
      label = 'بقي على الإمساك';
      value = formatRemaining(t.fajr.difference(s.now));
      note = 'أذان الفجر ${formatTime(t.fajr)}';
    } else if (s.now.isBefore(t.maghrib)) {
      label = 'بقي على الإفطار';
      value = formatRemaining(t.maghrib.difference(s.now));
      note = 'أذان المغرب ${formatTime(t.maghrib)}';
    } else {
      label = 'تقبّل الله صيامك';
      value = 'اليوم ${ar(day)}';
      note = 'العشاء والتراويح ${formatTime(t.isha)}';
    }
    return TilePanel(
      lanterns: true,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 26),
      child: SizedBox(
        width: double.infinity,
        child: Column(children: [
          Text(label, style: const TextStyle(fontSize: 16, color: Color(0xFFCFE0E0))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 38), // مكان الفوانيس
            child: FittedBox(
              child: Text(value,
                  style: const TextStyle(
                      fontFamily: kDisplayFont, wordSpacing: 4,
                      fontSize: 42, height: 1.5, color: Colors.white)),
            ),
          ),
          Text(note, style: const TextStyle(fontSize: 15, color: kSaffron)),
        ]),
      ),
    );
  }
}

class _Dua extends StatelessWidget {
  final String title, text, source;
  const _Dua(this.title, this.text, this.source);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: TextStyle(fontSize: 14, color: p.primary)),
        Text(text,
            style: TextStyle(
                fontFamily: kNaskhFont, fontSize: 22, height: 1.95, color: p.ink)),
        Text(source, style: TextStyle(fontSize: 13, color: p.muted)),
      ]),
    );
  }
}

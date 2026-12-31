import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/hijri_service.dart';
import '../services/prayer_state.dart';
import '../utils/arabic_text.dart';
import '../widgets/kit.dart';

/// (الاسم، الشهر الهجري، اليوم)
const _events = [
  ('رأس السنة الهجرية', 1, 1),
  ('عاشوراء', 1, 10),
  ('المولد النبوي', 3, 12),
  ('الإسراء والمعراج', 7, 27),
  ('أول رمضان', 9, 1),
  ('ليلة السابع والعشرين', 9, 27),
  ('عيد الفطر', 10, 1),
  ('يوم عرفة', 12, 9),
  ('عيد الأضحى', 12, 10),
];

class IslamicCalendarScreen extends StatefulWidget {
  const IslamicCalendarScreen({super.key});
  @override
  State<IslamicCalendarScreen> createState() => _IslamicCalendarScreenState();
}

class _IslamicCalendarScreenState extends State<IslamicCalendarScreen> {
  int _shift = 0; // أشهر عن الشهر الحالي

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = context.watch<PrayerState>().now;
    final today = HijriService.of(now);
    final m = today.year * 12 + today.month - 1 + _shift;
    final (year, month) = (m ~/ 12, m % 12 + 1);
    final first = HijriService.toGregorian(year, month, 1);
    final length = HijriService.daysInMonth(year, month);
    final lead = (first.weekday + 1) % 7; // الأسبوع يبدأ السبت
    final upcoming = [
      for (final (name, em, ed) in _events)
        () {
          var date = HijriService.toGregorian(today.year, em, ed);
          if (daysBetween(now, date) < 0) {
            date = HijriService.toGregorian(today.year + 1, em, ed);
          }
          return (name, date, daysBetween(now, date));
        }(),
    ]..sort((a, b) => a.$3.compareTo(b.$3));

    return Scaffold(
      appBar: AppBar(title: const Text('التقويم')),
      body: ListView(padding: kPagePadding, children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
          child: Column(children: [
            Row(children: [
              IconButton(
                  tooltip: 'الشهر السابق',
                  onPressed: () => setState(() => _shift--),
                  icon: const Icon(Icons.chevron_left)),
              Expanded(
                child: Text('${kHijriMonths[month - 1]} ${ar(year)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 22, color: p.ink)),
              ),
              IconButton(
                  tooltip: 'الشهر التالي',
                  onPressed: () => setState(() => _shift++),
                  icon: const Icon(Icons.chevron_right)),
            ]),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final d in ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'])
                  Center(
                      child: Text(d,
                          style: TextStyle(fontSize: 13, color: p.muted))),
                for (var i = 0; i < lead; i++) const SizedBox.shrink(),
                for (var d = 1; d <= length; d++)
                  _DayCell(
                    day: d,
                    gregorian: DateTime(first.year, first.month, first.day + d - 1),
                    isToday: _shift == 0 && d == today.day,
                    event: _events.any((e) => e.$2 == month && e.$3 == d),
                  ),
              ],
            ),
          ]),
        ),
        const SectionTitle('المناسبات القادمة'),
        TileGroup(children: [
          for (final (name, date, left) in upcoming)
            RowTile(
              title: name,
              subtitle: '${kWeekdays[date.weekday - 1]} ${formatDate(date)}',
              trailing: Text(left == 0 ? 'اليوم' : 'بعد ${inDays(left)}',
                  style: TextStyle(fontSize: 14, color: p.primary)),
            ),
        ]),
        const SizedBox(height: 14),
        Text(
            'التقويم حسابي (أم القرى)، وقد يختلف يوماً عن رؤية الهلال في بلدك. يمكنك تعديله من الإعدادات.',
            style: TextStyle(fontSize: 13, height: 1.8, color: p.muted)),
      ]),
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final DateTime gregorian;
  final bool isToday, event;
  const _DayCell(
      {required this.day, required this.gregorian, required this.isToday, required this.event});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final on = Theme.of(context).colorScheme.onPrimary;
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
          color: isToday ? p.primary : event ? p.tint : null,
          borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(children: [
        Text(ar(day),
            style: TextStyle(
                fontSize: 16,
                height: 1.25,
                fontWeight: isToday || event ? FontWeight.w600 : FontWeight.w400,
                color: isToday ? on : p.ink)),
        Text(ar(gregorian.day),
            style: TextStyle(
                fontSize: 11, height: 1.2, color: isToday ? on : p.muted)),
        ]),
      ),
    );
  }
}

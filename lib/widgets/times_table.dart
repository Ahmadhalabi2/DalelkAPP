import 'package:flutter/material.dart';
import '../services/hijri_service.dart';
import '../services/prayer_times_service.dart';
import 'kit.dart';

/// جدول مواقيت لعدة أيام. في رمضان يصبح إمساكية: العمود الأول رقم يوم الصيام.
class TimesTable extends StatelessWidget {
  final SavedLocation location;
  final DateTime from;
  final int count;
  final bool ramadan;
  const TimesTable({
    super.key,
    required this.location,
    required this.from,
    required this.count,
    this.ramadan = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = DateTime.now();
    Widget cell(String t, {bool strong = false, Color? color, int flex = 2}) =>
        Expanded(
          flex: flex,
          child: Text(t,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
                  color: color ?? p.ink)),
        );
    Widget row(List<Widget> cells, {Color? color}) => Container(
          color: color,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          child: Row(children: cells),
        );
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(children: [
        row(color: p.tint, [
          cell(ramadan ? 'رمضان' : 'اليوم', strong: true, flex: 3),
          for (final h in ['الفجر', 'الظهر', 'العصر', ramadan ? 'الإفطار' : 'المغرب', 'العشاء'])
            cell(h, strong: true),
        ]),
        for (var i = 0; i < count; i++)
          () {
            final date = DateTime(from.year, from.month, from.day + i);
            final t = PrayerTimesService.calculate(location, date);
            final isToday = daysBetween(now, date) == 0;
            final label = ramadan
                ? '${ar(i + 1)}  ${ar(date.day)}/${ar(date.month)}'
                : '${ar(date.day)}/${ar(date.month)}';
            return row(color: isToday ? p.primary.withValues(alpha: .14) : null, [
              cell(label, strong: isToday, flex: 3,
                  color: date.weekday == DateTime.friday ? p.accent : null),
              cell(formatClock(t.fajr), strong: ramadan),
              cell(formatClock(t.dhuhr)),
              cell(formatClock(t.asr)),
              cell(formatClock(t.maghrib), strong: ramadan),
              cell(formatClock(t.isha)),
            ]);
          }(),
      ]),
    );
  }
}

import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/arabic_format.dart';
import '../utils/arabic_text.dart';

class HijriDate {
  final int year, month, day;
  const HijriDate(this.year, this.month, this.day);

  @override
  String toString() => '${ar(day)} ${kHijriMonths[month - 1]} ${ar(year)}';
}

/// التاريخ الهجري (أم القرى) مع تعديل يدوي بيوم أو يومين حسب رؤية الهلال في بلد المستخدم.
class HijriService {
  static const _key = 'hijri_offset';
  static int offset = 0;

  static void read(SharedPreferences prefs) =>
      offset = prefs.getInt(_key) ?? 0;

  static Future<void> setOffset(int days) async {
    offset = days;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, days);
  }

  static HijriDate of(DateTime d) {
    final h = HijriCalendar.fromDate(DateTime(d.year, d.month, d.day + offset));
    return HijriDate(h.hYear, h.hMonth, h.hDay);
  }

  static DateTime toGregorian(int year, int month, int day) {
    final g = HijriCalendar().hijriToGregorian(year, month, day);
    return DateTime(g.year, g.month, g.day - offset);
  }

  static int daysInMonth(int year, int month) =>
      HijriCalendar().getDaysInMonth(year, month);
}

enum SeasonKind { none, beforeRamadan, ramadan, eidFitr, eidAdha }

/// الموسم الحالي: يغيّر الواجهة الرئيسية والتنبيهات.
class Season {
  final SeasonKind kind;

  /// رقم اليوم داخل الموسم (يبدأ من 1)، أو الأيام الباقية قبل رمضان.
  final int day;
  const Season(this.kind, this.day);

  static const _announceBefore = 60;

  static Season at(DateTime now) {
    final h = HijriService.of(now);
    if (h.month == 9) return Season(SeasonKind.ramadan, h.day);
    if (h.month == 10 && h.day <= 3) return Season(SeasonKind.eidFitr, h.day);
    if (h.month == 12 && h.day >= 10 && h.day <= 13) {
      return Season(SeasonKind.eidAdha, h.day - 9);
    }
    if (h.month < 9) {
      final left = daysBetween(now, HijriService.toGregorian(h.year, 9, 1));
      if (left <= _announceBefore) return Season(SeasonKind.beforeRamadan, left);
    }
    return const Season(SeasonKind.none, 0);
  }

  /// سنة رمضان القادم أو الحالي.
  static int ramadanYear(DateTime now) {
    final h = HijriService.of(now);
    return h.month > 9 ? h.year + 1 : h.year;
  }
}

int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;

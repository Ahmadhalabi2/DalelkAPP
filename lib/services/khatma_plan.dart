import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/arabic_format.dart';
import 'hijri_service.dart';
import 'notification_service.dart';
import 'quran_api.dart';

/// خطة ختم القرآن حتى تاريخ: ورد كل يوم يُحسب من الباقي، فمن تأخّر يتوزّع عليه الفرق.
@immutable
class KhatmaPlan {
  final DateTime end;

  /// آخر صفحة أتمّها، و0 قبل البداية.
  final int reached;

  /// أين كان عند بداية [day]، ليبقى ورد اليوم ثابتاً أثناء القراءة.
  final int base;
  final DateTime day;

  const KhatmaPlan(
      {required this.end, this.reached = 0, this.base = 0, required this.day});

  static const total = QuranApi.totalPages;
  static const _key = 'khatma_plan';
  static const khatmatKey = 'quran_khatmat';
  static const defaultHour = 20; // تذكير الورد

  static final current = ValueNotifier<KhatmaPlan?>(null);

  static DateTime _date(DateTime d) => DateTime(d.year, d.month, d.day);

  /// الخطة كما هي في يوم [now]: يوم جديد يبدأ من حيث وصل.
  KhatmaPlan on(DateTime now) => daysBetween(day, now) == 0
      ? this
      : KhatmaPlan(end: end, reached: reached, base: reached, day: _date(now));

  /// الأيام الباقية ومنها اليوم. من فاته الموعد يبقى له يوم واحد.
  int get daysLeft => max(1, daysBetween(day, end) + 1);
  bool get overdue => daysBetween(day, end) < 0;

  /// الصفحة التي ينتهي عندها ورد اليوم.
  int get target => base + ((total - base) / daysLeft).ceil();
  int get todayPages => target - base;
  int get left => max(0, target - reached);
  bool get doneToday => reached >= target;
  bool get finished => reached >= total;
  int get nextPage => min(total, reached + 1);

  static String pages(int n) =>
      countNoun(n, 'صفحة واحدة', 'صفحتان', 'صفحات', 'صفحة');

  /// «١٢ صفحة، من ٤٣ إلى ٥٤»
  String get summary => left == 1
      ? 'بقيت صفحة واحدة: ${ar(target)}'
      : '${pages(left)}، من ${ar(nextPage)} إلى ${ar(target)}';

  /// نهاية رمضان الحالي أو القادم.
  static DateTime endOfRamadan(DateTime now) {
    final y = Season.ramadanYear(now);
    return HijriService.toGregorian(y, 9, HijriService.daysInMonth(y, 9));
  }

  // ─── الحفظ ───────────────────────────────────
  static void read(SharedPreferences prefs) {
    try {
      final j = jsonDecode(prefs.getString(_key)!) as Map<String, dynamic>;
      final reached = (j['reached'] as int).clamp(0, total);
      current.value = KhatmaPlan(
        end: DateTime.parse(j['end'] as String),
        reached: reached,
        base: (j['base'] as int).clamp(0, reached),
        day: DateTime.parse(j['day'] as String),
      );
    } catch (_) {
      current.value = null; // لا خطة، أو ملف تالف
    }
  }

  static Future<void> _set(KhatmaPlan? plan) async {
    current.value = plan;
    final prefs = await SharedPreferences.getInstance();
    if (plan == null) {
      await prefs.remove(_key);
    } else {
      String iso(DateTime d) => d.toIso8601String().substring(0, 10);
      await prefs.setString(
          _key,
          jsonEncode({
            'end': iso(plan.end),
            'reached': plan.reached,
            'base': plan.base,
            'day': iso(plan.day),
          }));
    }
    // لا ننتظر الجدولة: الواجهة تتحدّث فوراً
    unawaited(NotificationService.scheduleAzkar()
        .catchError((Object e) => debugPrint('Khatma reminder failed: $e')));
  }

  static Future<void> start(DateTime end, {int from = 0, DateTime? now}) => _set(
      KhatmaPlan(end: _date(end), reached: from, base: from, day: _date(now ?? DateTime.now())));

  static Future<void> cancel() => _set(null);

  /// يسجّل أنه أتمّ حتى [page]. يعيد true إذا ختم.
  static Future<bool> reach(int page, {DateTime? now}) async {
    final plan = current.value?.on(now ?? DateTime.now());
    if (plan == null) return false;
    final next = KhatmaPlan(
        end: plan.end,
        reached: page.clamp(0, total),
        base: min(plan.base, page.clamp(0, total)),
        day: plan.day);
    if (!next.finished) {
      await _set(next);
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(khatmatKey, (prefs.getInt(khatmatKey) ?? 0) + 1);
    await _set(null);
    return true;
  }
}

/// يتابع القارئ: صفحة بقي عليها وقتاً كافياً تُحسب، إن كانت هي التالية في الخطة.
/// التصفّح السريع أو فتح سورة أخرى لا يغيّر الخطة.
class KhatmaTracker {
  static const dwell = Duration(seconds: 8);
  final VoidCallback onFinished;
  KhatmaTracker({required this.onFinished});
  Timer? _timer;

  void open(int page) {
    _timer?.cancel();
    _timer = Timer(dwell, () async {
      if (KhatmaPlan.current.value?.nextPage != page) return;
      if (await KhatmaPlan.reach(page)) onFinished();
    });
  }

  void dispose() => _timer?.cancel();
}

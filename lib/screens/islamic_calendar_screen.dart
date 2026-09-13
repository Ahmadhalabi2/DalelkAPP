import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

const _kPrimary = Color(0xFF1b4332);
const _kAccent  = Color(0xFFC5A059);

class _IslamicEvent {
  final String name;
  final int hijriMonth;
  final int hijriDay;
  final String desc;
  final IconData icon;
  final Color color;

  const _IslamicEvent({
    required this.name,
    required this.hijriMonth,
    required this.hijriDay,
    required this.desc,
    required this.icon,
    required this.color,
  });
}

const _events = [
  _IslamicEvent(name: 'رأس السنة الهجرية', hijriMonth: 1,  hijriDay: 1,
    desc: 'بداية العام الهجري الجديد', icon: Icons.celebration_rounded,
    color: Color(0xFF1b4332)),
  _IslamicEvent(name: 'عاشوراء', hijriMonth: 1, hijriDay: 10,
    desc: 'يوم صيام مستحب — صيام يوم عاشوراء يكفّر سنة ماضية',
    icon: Icons.star_rounded, color: Color(0xFF5C6BC0)),
  _IslamicEvent(name: 'المولد النبوي الشريف', hijriMonth: 3, hijriDay: 12,
    desc: 'ذكرى مولد النبي محمد ﷺ',
    icon: Icons.mosque_rounded, color: Color(0xFFC5A059)),
  _IslamicEvent(name: 'الإسراء والمعراج', hijriMonth: 7, hijriDay: 27,
    desc: 'ليلة رُفع فيها النبي ﷺ إلى السماوات العُلا',
    icon: Icons.nightlight_round, color: Color(0xFF7B1FA2)),
  _IslamicEvent(name: 'بداية رمضان', hijriMonth: 9, hijriDay: 1,
    desc: 'بداية شهر رمضان المبارك',
    icon: Icons.cruelty_free_rounded, color: Color(0xFF00897B)),
  _IslamicEvent(name: 'ليلة القدر', hijriMonth: 9, hijriDay: 27,
    desc: 'خير من ألف شهر — في العشر الأواخر من رمضان',
    icon: Icons.brightness_5_rounded, color: Color(0xFFD4AF37)),
  _IslamicEvent(name: 'عيد الفطر', hijriMonth: 10, hijriDay: 1,
    desc: 'عيد الفطر المبارك بعد رمضان',
    icon: Icons.favorite_rounded, color: Color(0xFF43A047)),
  _IslamicEvent(name: 'يوم عرفة', hijriMonth: 12, hijriDay: 9,
    desc: 'صيامه يكفّر سنتين — ركن الحج الأعظم',
    icon: Icons.location_on_rounded, color: Color(0xFFEF6C00)),
  _IslamicEvent(name: 'عيد الأضحى', hijriMonth: 12, hijriDay: 10,
    desc: 'عيد الأضحى المبارك',
    icon: Icons.celebration_rounded, color: Color(0xFF8D6E63)),
];

class IslamicCalendarScreen extends StatefulWidget {
  const IslamicCalendarScreen({super.key});
  @override
  State<IslamicCalendarScreen> createState() => _IslamicCalendarScreenState();
}

class _IslamicCalendarScreenState extends State<IslamicCalendarScreen> {
  late HijriCalendar _today;
  late List<_EventWithDays> _sorted;

  @override
  void initState() {
    super.initState();
    _today  = HijriCalendar.now();
    _sorted = _buildSorted();
  }

  List<_EventWithDays> _buildSorted() {
    final now      = DateTime.now();
    final results  = <_EventWithDays>[];

    for (final e in _events) {
      // نحسب التاريخ الميلادي لهذا الحدث في السنة الهجرية الحالية
      HijriCalendar hijri = HijriCalendar();
      hijri.hYear  = _today.hYear;
      hijri.hMonth = e.hijriMonth;
      hijri.hDay   = e.hijriDay;

      DateTime greg = hijri.hijriToGregorian(
          hijri.hYear, hijri.hMonth, hijri.hDay);

      // إذا فات هذا العام، جرّب السنة القادمة
      if (greg.isBefore(now.subtract(const Duration(days: 1)))) {
        hijri.hYear++;
        greg = hijri.hijriToGregorian(
            hijri.hYear, hijri.hMonth, hijri.hDay);
      }

      final diff = greg.difference(now).inDays + 1;
      results.add(_EventWithDays(event: e, gregorian: greg, daysLeft: diff));
    }

    results.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('المناسبات الإسلامية',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: _kPrimary,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1,
              color: isDark ? Colors.grey[800] : Colors.grey[300]),
        ),
      ),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // التاريخ الهجري اليوم
          _buildTodayCard(isDark),
          const SizedBox(height: 20),

          // المناسبة القادمة
          if (_sorted.isNotEmpty) ...[
            _buildNextEventCard(_sorted.first, isDark),
            const SizedBox(height: 20),
          ],

          // كل المناسبات
          Text('جميع المناسبات',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : _kPrimary)),
          const SizedBox(height: 12),
          ..._sorted.map((e) => _buildEventCard(e, isDark)),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: -1),
    );
  }

  Widget _buildTodayCard(bool isDark) {
    final months = [
      'محرم','صفر','ربيع الأول','ربيع الثاني',
      'جمادى الأولى','جمادى الثانية','رجب','شعبان',
      'رمضان','شوال','ذو القعدة','ذو الحجة',
    ];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [_kPrimary, Color(0xFF2d6a4f)],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: _kPrimary.withOpacity(0.3),
            blurRadius: 15, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle),
          child: const Icon(Icons.calendar_today_rounded,
              color: _kAccent, size: 28),
        ),
        const SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('اليوم الهجري',
              style: TextStyle(color: Colors.white60, fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            '${_today.hDay} ${months[_today.hMonth - 1]} ${_today.hYear}هـ',
            style: const TextStyle(
                color: Colors.white, fontSize: 20,
                fontWeight: FontWeight.bold),
          ),
          Text(
            '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}م',
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
        ]),
      ]),
    );
  }

  Widget _buildNextEventCard(_EventWithDays e, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: e.event.color.withOpacity(isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: e.event.color.withOpacity(0.3), width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: e.event.color.withOpacity(0.15),
                shape: BoxShape.circle),
            child: Icon(e.event.icon, color: e.event.color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              const Text('المناسبة القادمة',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              Text(e.event.name,
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87)),
            ]),
          ),
          // العد التنازلي
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: e.event.color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(children: [
              Text(
                e.daysLeft <= 0 ? 'اليوم' : '${e.daysLeft}',
                style: const TextStyle(
                    color: Colors.white, fontSize: 22,
                    fontWeight: FontWeight.bold),
              ),
              if (e.daysLeft > 0)
                const Text('يوم',
                    style: TextStyle(color: Colors.white70, fontSize: 11)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Text(e.event.desc,
            style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey[300] : Colors.grey[700])),
        const SizedBox(height: 8),
        Text(
          '${e.gregorian.day}/${e.gregorian.month}/${e.gregorian.year}',
          style: TextStyle(
              fontSize: 12, color: e.event.color,
              fontWeight: FontWeight.w600),
        ),
      ]),
    );
  }

  Widget _buildEventCard(_EventWithDays e, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.15 : 0.04),
            blurRadius: 10)],
      ),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
              color: e.event.color.withOpacity(0.12),
              shape: BoxShape.circle),
          child: Icon(e.event.icon, color: e.event.color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(e.event.name,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15,
                    color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 3),
            Text(
              '${e.gregorian.day}/${e.gregorian.month}/${e.gregorian.year}',
              style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[400] : Colors.grey[600]),
            ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: e.daysLeft <= 7
                ? e.event.color.withOpacity(0.15)
                : (isDark ? Colors.grey[800] : Colors.grey[100]),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            e.daysLeft <= 0 ? 'اليوم' : '${e.daysLeft} يوم',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.bold,
                color: e.daysLeft <= 7
                    ? e.event.color
                    : (isDark ? Colors.grey[400] : Colors.grey[600])),
          ),
        ),
      ]),
    );
  }
}

class _EventWithDays {
  final _IslamicEvent event;
  final DateTime gregorian;
  final int daysLeft;
  const _EventWithDays(
      {required this.event,
      required this.gregorian,
      required this.daysLeft});
}

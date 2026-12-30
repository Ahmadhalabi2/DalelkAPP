import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFC5A059);
const _kAccentL    = Color(0xFFE8C87A);

class _IslamicEvent {
  final String   name;
  final int      hijriMonth;
  final int      hijriDay;
  final String   desc;
  final IconData icon;
  final Color    color;
  const _IslamicEvent({required this.name, required this.hijriMonth,
      required this.hijriDay, required this.desc,
      required this.icon, required this.color});
}

const _events = [
  _IslamicEvent(name: 'رأس السنة الهجرية', hijriMonth: 1,  hijriDay: 1,
    desc: 'بداية العام الهجري الجديد',
    icon: Icons.celebration_rounded,       color: Color(0xFF1b4332)),
  _IslamicEvent(name: 'عاشوراء',           hijriMonth: 1,  hijriDay: 10,
    desc: 'صيام يوم عاشوراء يكفّر سنة ماضية',
    icon: Icons.star_rounded,              color: Color(0xFF5C6BC0)),
  _IslamicEvent(name: 'المولد النبوي',     hijriMonth: 3,  hijriDay: 12,
    desc: 'ذكرى مولد النبي محمد ﷺ',
    icon: Icons.mosque_rounded,            color: Color(0xFFC5A059)),
  _IslamicEvent(name: 'الإسراء والمعراج', hijriMonth: 7,  hijriDay: 27,
    desc: 'ليلة رُفع فيها النبي ﷺ إلى السماوات',
    icon: Icons.nightlight_round,          color: Color(0xFF7B1FA2)),
  _IslamicEvent(name: 'بداية رمضان',      hijriMonth: 9,  hijriDay: 1,
    desc: 'بداية شهر رمضان المبارك',
    icon: Icons.cruelty_free_rounded,      color: Color(0xFF00897B)),
  _IslamicEvent(name: 'ليلة القدر',       hijriMonth: 9,  hijriDay: 27,
    desc: 'خير من ألف شهر — العشر الأواخر',
    icon: Icons.brightness_5_rounded,      color: Color(0xFFD4AF37)),
  _IslamicEvent(name: 'عيد الفطر',        hijriMonth: 10, hijriDay: 1,
    desc: 'عيد الفطر المبارك بعد رمضان',
    icon: Icons.favorite_rounded,          color: Color(0xFF43A047)),
  _IslamicEvent(name: 'يوم عرفة',         hijriMonth: 12, hijriDay: 9,
    desc: 'صيامه يكفّر سنتين — ركن الحج الأعظم',
    icon: Icons.location_on_rounded,       color: Color(0xFFEF6C00)),
  _IslamicEvent(name: 'عيد الأضحى',       hijriMonth: 12, hijriDay: 10,
    desc: 'عيد الأضحى المبارك',
    icon: Icons.celebration_rounded,       color: Color(0xFF8D6E63)),
];

class _EventWithDays {
  final _IslamicEvent event;
  final DateTime gregorian;
  final int daysLeft;
  const _EventWithDays(
      {required this.event, required this.gregorian, required this.daysLeft});
}

class IslamicCalendarScreen extends StatefulWidget {
  const IslamicCalendarScreen({super.key});
  @override
  State<IslamicCalendarScreen> createState() =>
      _IslamicCalendarScreenState();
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
    final now = DateTime.now();
    return _events.map((e) {
      HijriCalendar h = HijriCalendar()
        ..hYear  = _today.hYear
        ..hMonth = e.hijriMonth
        ..hDay   = e.hijriDay;
      DateTime greg =
          h.hijriToGregorian(h.hYear, h.hMonth, h.hDay);
      if (greg.isBefore(now.subtract(const Duration(days: 1)))) {
        h.hYear++;
        greg = h.hijriToGregorian(h.hYear, h.hMonth, h.hDay);
      }
      return _EventWithDays(
          event: e,
          gregorian: greg,
          daysLeft: greg.difference(now).inDays + 1);
    }).toList()
      ..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
        extendBodyBehindAppBar: true,
        drawer: const AppDrawer(),
        bottomNavigationBar: const BottomNavBar(currentIndex: -1),
        appBar: _buildAppBar(isDark),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHero(isDark, size)),

            // next event
            if (_sorted.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                sliver: SliverToBoxAdapter(
                    child: _buildNextCard(_sorted.first, isDark)),
              ),

            // section label
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
              sliver: SliverToBoxAdapter(
                  child: _sectionLabel('جميع المناسبات', isDark)),
            ),

            // list
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _buildEventRow(_sorted[i], isDark),
                  childCount: _sorted.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Builder(builder: (ctx) => IconButton(
        icon: Container(width: 36, height: 36,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.menu_rounded, color: Colors.white, size: 19)),
        onPressed: () => Scaffold.of(ctx).openDrawer(),
      )),
      title: const Text('المناسبات الإسلامية',
          style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
              fontWeight: FontWeight.bold, color: Colors.white,
              shadows: [Shadow(color: Colors.black26, blurRadius: 8)])),
      centerTitle: true,
    );
  }

  Widget _buildHero(bool isDark, Size size) {
    final months = ['محرم','صفر','ربيع الأول','ربيع الثاني',
        'جمادى الأولى','جمادى الثانية','رجب','شعبان',
        'رمضان','شوال','ذو القعدة','ذو الحجة'];
    final now = DateTime.now();

    return Stack(children: [
      ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(44),
          bottomRight: Radius.circular(44),
        ),
        child: Container(
          width: double.infinity,
          height: size.height * 0.3,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF0a2218), _kPrimary]
                  : [_kPrimary, _kPrimaryMid],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
          ),
          child: CustomPaint(painter: _CalendarBgPainter()),
        ),
      ),
      SizedBox(
        height: size.height * 0.3,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
            child: Column(mainAxisAlignment: MainAxisAlignment.end,
                children: [
              // hijri date card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                      color: _kAccent.withOpacity(0.3), width: 1),
                ),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _kAccent.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.calendar_today_rounded,
                        color: _kAccentL, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('اليوم الهجري',
                        style: TextStyle(color: Colors.white60, fontSize: 11)),
                    const SizedBox(height: 2),
                    Text(
                      '${_today.hDay} ${months[_today.hMonth - 1]} ${_today.hYear} هـ',
                      style: const TextStyle(color: Colors.white,
                          fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${now.day}/${now.month}/${now.year}',
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 12),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _buildNextCard(_EventWithDays e, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: e.event.color.withOpacity(isDark ? 0.12 : 0.07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: e.event.color.withOpacity(0.3), width: 1.5),
        boxShadow: [BoxShadow(
          color: e.event.color.withOpacity(0.12),
          blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: e.event.color.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(e.event.icon, color: e.event.color, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: e.event.color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('المناسبة القادمة',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                    color: Colors.grey)),
          ),
          const SizedBox(height: 4),
          Text(e.event.name, style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF1a1a1a))),
          const SizedBox(height: 2),
          Text(e.event.desc, style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.grey[400] : Colors.grey[600])),
          const SizedBox(height: 4),
          Text(
            '${e.gregorian.day}/${e.gregorian.month}/${e.gregorian.year}',
            style: TextStyle(fontSize: 11, color: e.event.color,
                fontWeight: FontWeight.w600),
          ),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
              color: e.event.color,
              borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Text(
              e.daysLeft <= 0 ? 'اليوم' : '${e.daysLeft}',
              style: const TextStyle(color: Colors.white, fontSize: 24,
                  fontWeight: FontWeight.w900, fontFamily: 'Cairo'),
            ),
            if (e.daysLeft > 0)
              const Text('يوم', style: TextStyle(
                  color: Colors.white70, fontSize: 10)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildEventRow(_EventWithDays e, bool isDark) {
    final isSoon = e.daysLeft <= 14;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(isDark ? 0.15 : 0.04),
          blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color: e.event.color.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(e.event.icon, color: e.event.color, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.event.name, style: TextStyle(
              fontWeight: FontWeight.w700, fontSize: 14,
              color: isDark ? Colors.white : const Color(0xFF1a1a1a))),
          const SizedBox(height: 2),
          Text(
            '${e.gregorian.day}/${e.gregorian.month}/${e.gregorian.year}',
            style: TextStyle(fontSize: 11,
                color: isDark ? Colors.grey[500] : Colors.grey[500]),
          ),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSoon
                ? e.event.color.withOpacity(0.15)
                : (isDark ? Colors.grey[800] : Colors.grey[100]),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            e.daysLeft <= 0 ? 'اليوم' : '${e.daysLeft} يوم',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                color: isSoon ? e.event.color
                    : (isDark ? Colors.grey[400] : Colors.grey[600])),
          ),
        ),
      ]),
    );
  }

  Widget _sectionLabel(String text, bool isDark) {
    return Row(children: [
      Container(width: 4, height: 18,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [_kAccent, _kAccentL],
                begin: Alignment.topCenter, end: Alignment.bottomCenter),
            borderRadius: BorderRadius.circular(4),
          )),
      const SizedBox(width: 10),
      Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
          color: isDark ? Colors.white : const Color(0xFF1a1a1a))),
    ]);
  }
}

class _CalendarBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 1; i <= 6; i++) {
      canvas.drawCircle(Offset(size.width, 0), i * 55.0, p);
    }
    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(Offset(0, size.height), i * 60.0, p);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

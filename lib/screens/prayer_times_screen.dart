import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:hijri/hijri_calendar.dart';
import '../services/prayer_times_service.dart';
import '../utils/arabic_text.dart';
import '../services/notification_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';
import '../theme/app_colors.dart';
import '../widgets/app_top_bar.dart';

// ─────────────────────────────────────────────
//  Constants
// ─────────────────────────────────────────────

String _getHijriDate() {
  final now = HijriCalendar.now();
  return '${now.hDay} ${kHijriMonths[now.hMonth - 1]} ${now.hYear} هـ';
}

// ─────────────────────────────────────────────
//  Prayer meta
// ─────────────────────────────────────────────
class _PrayerMeta {
  final String name;
  final String key;
  final IconData icon;
  final String description;
  const _PrayerMeta(this.name, this.key, this.icon, this.description);
}

const _prayersMeta = [
  _PrayerMeta('الفجر',   'fajr',    FontAwesomeIcons.cloudMoon,  'قبل شروق الشمس'),
  _PrayerMeta('الشروق',  'sunrise', FontAwesomeIcons.sun,         'شروق الشمس'),
  _PrayerMeta('الظهر',   'dhuhr',   FontAwesomeIcons.solidSun,   'زوال الشمس'),
  _PrayerMeta('العصر',   'asr',     FontAwesomeIcons.cloudSun,   'بعد الزوال'),
  _PrayerMeta('المغرب',  'maghrib', FontAwesomeIcons.cloudMoonRain,'غروب الشمس'),
  _PrayerMeta('العشاء',  'isha',    FontAwesomeIcons.moon,        'بعد الغروب'),
];

// ─────────────────────────────────────────────
//  Screen
// ─────────────────────────────────────────────
class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});
  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen>
    with SingleTickerProviderStateMixin {

  DailyPrayers? prayerTimes;
  bool isLoading = true;
  String cityName    = 'جاري تحديد الموقع...';
  String countryName = '';

  late AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _initLocation();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  // ─── Location helpers ─────────────────────────
  Future<void> _initLocation() async {
    // المواقيت المحفوظة تظهر فوراً بدون انتظار GPS أو إنترنت
    final saved = await PrayerTimesService.savedLocation();
    if (!mounted) return;
    if (saved != null) _show(saved);
    await _getCurrentLocation();
  }

  void _show(SavedLocation loc) => setState(() {
        prayerTimes = PrayerTimesService.calculate(loc, DateTime.now());
        isLoading = false;
      });

  Future<void> _getCurrentLocation() async {
    try {
      setState(() => isLoading = prayerTimes == null);
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        final granted = await _showPermissionDialog();
        if (!granted) { setState(() => isLoading = false); return; }
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showSnack('تم رفض إذن الموقع');
          setState(() => isLoading = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showSnack('الرجاء تفعيل الموقع من الإعدادات');
        setState(() => isLoading = false);
        return;
      }

      await _proceedWithLocation();
    } catch (e) {
      setState(() => isLoading = false);
      _showSnack('خطأ في تحديد الموقع');
    }
  }

  Future<bool> _showPermissionDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.location_on_rounded,
                color: kPrimary, size: 22),
          ),
          const SizedBox(width: 12),
          const Text('الموقع الجغرافي',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        ]),
        content: const Text(
          'نحتاج إذن تحديد الموقع لعرض مواقيت الصلاة الدقيقة لمدينتك.',
          textAlign: TextAlign.right,
          style: TextStyle(height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء',
                style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 10),
            ),
            child: const Text('سماح',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _proceedWithLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final countryCode =
          await _resolveCity(position.latitude, position.longitude);
      final loc = SavedLocation(
          position.latitude, position.longitude, countryCode);
      await PrayerTimesService.saveLocation(loc);
      if (mounted) _show(loc);
    } catch (e) {
      debugPrint('Location failed: $e');
      if (!mounted) return;
      setState(() {
        isLoading = false;
        if (prayerTimes != null) cityName = 'آخر موقع محفوظ';
      });
      _showSnack(prayerTimes != null
          ? 'تعذّر تحديد الموقع — المواقيت حسب آخر موقع محفوظ'
          : 'خطأ في تحديد الموقع');
      return;
    }
    try {
      await NotificationService.schedulePrayers();
    } catch (e) {
      debugPrint('Error scheduling: $e');
      _showSnack('تعذّرت جدولة إشعارات الصلاة');
    }
  }

  /// يحدّث اسم المدينة ويعيد رمز الدولة (لاختيار طريقة الحساب).
  /// بدون إنترنت لا نخمّن المدينة، ونبقي رمز الدولة السابق.
  Future<String> _resolveCity(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(seconds: 10));
      final place = placemarks.firstOrNull;
      if (place != null) {
        final city = [
          place.locality, place.subAdministrativeArea, place.administrativeArea,
        ].firstWhere((c) => c != null && c.isNotEmpty, orElse: () => null);
        if (mounted) {
          setState(() {
            cityName    = city ?? 'موقعك الحالي';
            countryName = place.country ?? '';
          });
        }
        return place.isoCountryCode ?? '';
      }
    } catch (e) {
      debugPrint('Geocoding failed: $e');
    }
    if (mounted) {
      setState(() { cityName = 'موقعك الحالي'; countryName = ''; });
    }
    return (await PrayerTimesService.savedLocation())?.countryCode ?? '';
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.all(16),
      backgroundColor: kPrimary,
    ));
  }

  // ─── Prayer time helpers ───────────────────
  String _time(String key) {
    final p = prayerTimes;
    if (p == null) return '';
    return switch (key) {
      'fajr'    => formatTime24(p.fajr),
      'sunrise' => formatTime24(p.sunrise),
      'dhuhr'   => formatTime24(p.dhuhr),
      'asr'     => formatTime24(p.asr),
      'maghrib' => formatTime24(p.maghrib),
      'isha'    => formatTime24(p.isha),
      _         => '',
    };
  }

  int _toMin(String t) {
    try { final p = t.split(':'); return int.parse(p[0]) * 60 + int.parse(p[1]); }
    catch (_) { return 0; }
  }

  int get _nowMin => DateTime.now().hour * 60 + DateTime.now().minute;

  /// Index into _prayersMeta (excludes sunrise for "next prayer" logic)
  int _getNextPrayerIndex() {
    if (prayerTimes == null) return 0;
    final activePrayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    for (final key in activePrayerKeys) {
      final t = _time(key);
      if (t.isNotEmpty && _toMin(t) > _nowMin) {
        return _prayersMeta.indexWhere((p) => p.key == key);
      }
    }
    return 0; // back to fajr
  }

  bool _isCurrentPrayer(int idx) =>
      prayerTimes?.currentAt(DateTime.now()) == _prayersMeta[idx].name;

  String _getTimeRemaining() {
    if (prayerTimes == null) return '';
    final nIdx = _getNextPrayerIndex();
    final nt   = _time(_prayersMeta[nIdx].key);
    if (nt.isEmpty) return '';
    final diff = _toMin(nt) > _nowMin
        ? _toMin(nt) - _nowMin
        : (24 * 60 - _nowMin) + _toMin(nt);
    final h = diff ~/ 60;
    final m = diff % 60;
    return h > 0 ? '$h ساعة و $m دقيقة' : '$m دقيقة';
  }

  /// Progress 0–1 through the current prayer window
  double _getDayProgress() {
    final nowMin = _nowMin.toDouble();
    const fajrDefault = 5 * 60.0;
    const ishaDefault = 20 * 60.0;
    final fMin = prayerTimes == null
        ? fajrDefault : _toMin(_time('fajr')).toDouble();
    final iMin = prayerTimes == null
        ? ishaDefault : _toMin(_time('isha')).toDouble();
    if (nowMin < fMin) return 0.0;
    if (nowMin > iMin) return 1.0;
    return ((nowMin - fMin) / (iMin - fMin)).clamp(0.0, 1.0);
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final size      = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(),
        drawer: const AppDrawer(),
        body: isLoading
            ? _buildLoadingState(isDark)
            : RefreshIndicator(
                onRefresh: _getCurrentLocation,
                color: kAccent,
                backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                        child: _buildHeroHeader(isDark, size)),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => _buildPrayerRow(ctx, i, isDark),
                          childCount: _prayersMeta.length,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        bottomNavigationBar: const BottomNavBar(currentIndex: 4),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  AppBar
  // ─────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppTopBar(
      title: 'مواقيت الصلاة',
      actions: [
        TopBarButton(icon: Icons.refresh_rounded, onPressed: () {
            HapticFeedback.selectionClick();
            _getCurrentLocation();
          }),
      ],
    );
  }

  // ─────────────────────────────────────────────
  //  Loading
  // ─────────────────────────────────────────────
  Widget _buildLoadingState(bool isDark) {
    return Stack(
      children: [
        // same gradient header as loaded state
        Container(
          height: 320,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF0a2218), const Color(0xFF1b4332)]
                  : [kPrimary, kPrimaryMid],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
          ),
        ),
        Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedBuilder(
              animation: _shimmerCtrl,
              builder: (_, _) => Transform.rotate(
                angle: _shimmerCtrl.value * 2 * pi,
                child: Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: kAccent, width: 3),
                    gradient: SweepGradient(
                      colors: [kAccent.withValues(alpha: 0), kAccent],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'جاري تحديد موقعك...',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'نحتاج لحظة واحدة',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ]),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  //  Hero Header
  // ─────────────────────────────────────────────
  Widget _buildHeroHeader(bool isDark, Size size) {
    final nextIdx       = _getNextPrayerIndex();
    final nextMeta      = _prayersMeta[nextIdx];
    final nextTime      = _time(nextMeta.key);
    final timeRemaining = _getTimeRemaining();
    final progress      = _getDayProgress();

    return Stack(
      children: [
        // gradient background
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft:  Radius.circular(44),
            bottomRight: Radius.circular(44),
          ),
          child: Container(
            width: double.infinity,
            height: size.height * 0.52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [
                        const Color(0xFF0a2218),
                        const Color(0xFF1b4332),
                        const Color(0xFF0a2218),
                      ]
                    : [kPrimary, kPrimaryMid, kPrimary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: CustomPaint(painter: _PrayerBgPainter()),
          ),
        ),

        // content
        SizedBox(
          height: size.height * 0.52,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
              child: Column(
                children: [
                  // ── Date row ──────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Hijri date
                      _datePill(
                        FontAwesomeIcons.moon,
                        _getHijriDate(),
                      ),
                      // Gregorian date
                      _datePill(
                        FontAwesomeIcons.calendarDays,
                        '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                      ),
                    ],
                  ),

                  const Spacer(),

                  // ── Next prayer big card ───────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                          color: kAccent.withValues(alpha: 0.3), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 30,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // label
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: kAccent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'الصلاة القادمة',
                            style: TextStyle(
                              color: kAccentLight,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // icon
                            Container(
                              width: 56, height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const RadialGradient(
                                  colors: [kAccentLight, kAccent],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: kAccent.withValues(alpha: 0.4),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(nextMeta.icon,
                                  color: Colors.white, size: 24),
                            ),
                            const SizedBox(width: 18),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nextMeta.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  nextMeta.description,
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            // time
                            Text(
                              nextTime.length >= 5
                                  ? nextTime.substring(0, 5)
                                  : nextTime,
                              style: const TextStyle(
                                color: kAccentLight,
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Cairo',
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // progress bar
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Stack(
                                children: [
                                  Container(
                                    height: 6,
                                    color: Colors.white.withValues(alpha: 0.1),
                                  ),
                                  FractionallySizedBox(
                                    widthFactor: progress,
                                    child: Container(
                                      height: 6,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [kAccent, kAccentLight],
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                // remaining
                                Row(children: [
                                  const Icon(Icons.timer_outlined,
                                      color: Colors.white54, size: 13),
                                  const SizedBox(width: 5),
                                  Text(
                                    'باقي $timeRemaining',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12,
                                    ),
                                  ),
                                ]),
                                // city
                                Row(children: [
                                  const Icon(Icons.location_on_rounded,
                                      color: kAccent, size: 13),
                                  const SizedBox(width: 4),
                                  Text(
                                    countryName.isNotEmpty
                                        ? '$cityName · $countryName'
                                        : cityName,
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ]),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _datePill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: kAccentLight, size: 12),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Prayer row
  // ─────────────────────────────────────────────
  Widget _buildPrayerRow(BuildContext ctx, int index, bool isDark) {
    final meta      = _prayersMeta[index];
    final timeStr   = _time(meta.key);
    final isNext    = index == _getNextPrayerIndex();
    final isCurrent = _isCurrentPrayer(index);
    final isSunrise = meta.key == 'sunrise';

    // color logic
    Color cardBg;
    if (isCurrent) {
      cardBg = kPrimary;
    } else if (isNext) {
      cardBg = isDark
          ? kAccent.withValues(alpha: 0.1)
          : kAccent.withValues(alpha: 0.06);
    } else {
      cardBg = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: isNext && !isCurrent
            ? Border.all(color: kAccent, width: 1.5)
            : Border.all(color: Colors.transparent, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: isCurrent
                ? kPrimary.withValues(alpha: 0.35)
                : Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: isCurrent ? 20 : 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // icon container
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(
              gradient: isCurrent
                  ? const LinearGradient(
                      colors: [
                        Color(0x33FFFFFF),
                        Color(0x1AFFFFFF),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : LinearGradient(
                      colors: [
                        kAccent.withValues(alpha: isDark ? 0.2 : 0.12),
                        kAccent.withValues(alpha: isDark ? 0.1 : 0.06),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCurrent
                    ? Colors.white.withValues(alpha: 0.2)
                    : kAccent.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: Icon(
              meta.icon,
              size: 20,
              color: isCurrent ? Colors.white : kAccent,
            ),
          ),

          const SizedBox(width: 16),

          // name + description
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      meta.name,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: isCurrent ? Colors.white : (isDark ? Colors.white : const Color(0xFF1a1a1a)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isCurrent)
                      _badge('الآن', Colors.white, kPrimary),
                    if (isNext && !isCurrent)
                      _badge('قادمة', kPrimary, kAccent),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  meta.description,
                  style: TextStyle(
                    fontSize: 11,
                    color: isCurrent
                        ? Colors.white54
                        : (isDark ? Colors.grey[500] : Colors.grey[500]),
                  ),
                ),
              ],
            ),
          ),

          // time
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                timeStr.length >= 5 ? timeStr.substring(0, 5) : timeStr,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                  color: isCurrent ? Colors.white : kAccent,
                ),
              ),
              if (isSunrise)
                Text(
                  'ليس وقت صلاة',
                  style: TextStyle(
                    fontSize: 10,
                    color: isCurrent ? Colors.white54 : Colors.grey[400],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: bgColor.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: bgColor,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Painters
// ─────────────────────────────────────────────
class _PrayerBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // top-left arcs
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(Offset(0, 0), i * 70.0, paint);
    }

    // bottom-right arcs
    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(
          Offset(size.width, size.height), i * 80.0, paint);
    }

    // star dots
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.06);
    final rng = Random(42);
    for (int i = 0; i < 30; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width,
            rng.nextDouble() * size.height),
        rng.nextDouble() * 2 + 0.5,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

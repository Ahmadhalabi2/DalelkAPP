import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:hijri/hijri_calendar.dart';
import '../models/models.dart';
import '../services/prayer_times_api.dart';
import '../services/notification_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

// ─────────────────────────────────────────────
//  Constants
// ─────────────────────────────────────────────
const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFC5A059);
const _kAccentLight = Color(0xFFE8C87A);

String _getHijriDate() {
  final now = HijriCalendar.now();
  const months = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الثاني',
    'جمادى الأولى', 'جمادى الثانية', 'رجب', 'شعبان',
    'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];
  return '${now.hDay} ${months[now.hMonth - 1]} ${now.hYear} هـ';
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

  PrayerTime? prayerTimes;
  bool isLoading = true;
  Position? currentPosition;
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
  Future<void> _initLocation() => _getCurrentLocation();

  Future<void> _getCurrentLocation() async {
    try {
      setState(() => isLoading = true);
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

      await _proceedWithLocation(permission);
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
              color: _kPrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.location_on_rounded,
                color: _kPrimary, size: 22),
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
              backgroundColor: _kPrimary,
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

  Future<void> _proceedWithLocation(LocationPermission permission) async {
    try {
      setState(() => isLoading = true);
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      setState(() => currentPosition = position);
      await _getCityName(position.latitude, position.longitude);
      await loadPrayerTimes();
    } catch (e) {
      setState(() => isLoading = false);
      _showSnack('خطأ في تحديد الموقع');
    }
  }

  Future<void> _getCityName(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(seconds: 10));
      if (placemarks.isNotEmpty) {
        final place = placemarks[0];
        final city  = place.locality ??
            place.subAdministrativeArea ??
            place.administrativeArea;
        if (city != null) {
          setState(() {
            cityName    = city;
            countryName = place.country ?? '';
          });
          return;
        }
      }
    } catch (_) {}
    _fallbackCity(lat, lng);
  }

  void _fallbackCity(double lat, double lng) {
    if (lat > 34 && lng > 36)                               { cityName = 'دمشق';    countryName = 'سوريا'; }
    else if (lat > 29 && lat < 32 && lng > 34 && lng < 37) { cityName = 'عمّان';   countryName = 'الأردن'; }
    else if (lat > 29 && lng > 47 && lng < 57)              { cityName = 'الكويت';  countryName = 'الكويت'; }
    else if (lat > 22 && lng > 55 && lng < 58)              { cityName = 'دبي';     countryName = 'الإمارات'; }
    else if (lat > 29 && lng > 46 && lng < 52)              { cityName = 'الرياض';  countryName = 'السعودية'; }
    else if (lat > 29 && lat < 32 && lng > 30 && lng < 35)  { cityName = 'القاهرة'; countryName = 'مصر'; }
    else if (lat > 29 && lat < 38 && lng > 38 && lng < 49)  { cityName = 'بغداد';   countryName = 'العراق'; }
    else                                                      { cityName = 'موقعك الحالي'; countryName = ''; }
    setState(() {});
  }

  Future<void> loadPrayerTimes() async {
    if (currentPosition == null) { setState(() => isLoading = false); return; }
    setState(() => isLoading = true);
    try {
      final times = await PrayerTimesApi.getPrayerTimes(
          currentPosition!.latitude, currentPosition!.longitude, 3);
      setState(() { prayerTimes = times; isLoading = false; });
      await _cachePrayerTimes(times);
      await _schedulePrayerNotifications(times);
    } catch (_) {
      await _loadCachedPrayerTimes();
    }
  }

  Future<void> _cachePrayerTimes(PrayerTime t) async {
    await NotificationService.cachePrayerTimes({
      'Fajr': t.fajr, 'Sunrise': t.sunrise,
      'Dhuhr': t.dhuhr, 'Asr': t.asr,
      'Maghrib': t.maghrib, 'Isha': t.isha,
    });
  }

  Future<void> _loadCachedPrayerTimes() async {
    final cached = await NotificationService.getCachedPrayerTimes();
    if (cached != null && cached.isNotEmpty) {
      final now = DateTime.now();
      setState(() {
        prayerTimes = PrayerTime(
          fajr:    cached['Fajr']    ?? '',
          sunrise: cached['Sunrise'] ?? '',
          dhuhr:   cached['Dhuhr']   ?? '',
          asr:     cached['Asr']     ?? '',
          maghrib: cached['Maghrib'] ?? '',
          isha:    cached['Isha']    ?? '',
          date:    '${now.day}/${now.month}/${now.year}',
        );
        isLoading = false;
      });
      await _schedulePrayerNotifications(prayerTimes!);
      _showSnack('تم تحميل المواقيت المحفوظة');
    } else {
      setState(() => isLoading = false);
      _showSnack('لا تتوفر مواقيت. يرجى الاتصال بالإنترنت');
    }
  }

  Future<void> _schedulePrayerNotifications(PrayerTime t) async {
    try {
      final now = DateTime.now();
      final map = <String, DateTime>{};
      if (t.fajr.isNotEmpty)    map['الفجر']  = _parseTime(t.fajr, now);
      if (t.dhuhr.isNotEmpty)   map['الظهر']  = _parseTime(t.dhuhr, now);
      if (t.asr.isNotEmpty)     map['العصر']  = _parseTime(t.asr, now);
      if (t.maghrib.isNotEmpty) map['المغرب'] = _parseTime(t.maghrib, now);
      if (t.isha.isNotEmpty)    map['العشاء'] = _parseTime(t.isha, now);
      await NotificationService.schedulePrayerNotifications(map);
    } catch (e) {
      debugPrint('Error scheduling: $e');
    }
  }

  DateTime _parseTime(String t, DateTime date) {
    try {
      final p = t.split(':');
      return DateTime(date.year, date.month, date.day,
          int.parse(p[0]), int.parse(p[1]));
    } catch (_) { return date; }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.all(16),
      backgroundColor: _kPrimary,
    ));
  }

  // ─── Prayer time helpers ───────────────────
  String _time(String key) {
    switch (key) {
      case 'fajr':    return prayerTimes?.fajr    ?? '';
      case 'sunrise': return prayerTimes?.sunrise ?? '';
      case 'dhuhr':   return prayerTimes?.dhuhr   ?? '';
      case 'asr':     return prayerTimes?.asr     ?? '';
      case 'maghrib': return prayerTimes?.maghrib ?? '';
      case 'isha':    return prayerTimes?.isha    ?? '';
      default:        return '';
    }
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

  bool _isCurrentPrayer(int idx) {
    if (prayerTimes == null) return false;
    final key = _prayersMeta[idx].key;
    if (key == 'sunrise') return false;
    final activePrayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final prayerIndex = activePrayerKeys.indexOf(key);
    if (prayerIndex == -1) return false;
    final pMin = _toMin(_time(key));
    int nMin = 0;
    for (int i = prayerIndex + 1; i < activePrayerKeys.length; i++) {
      final nt = _time(activePrayerKeys[i]);
      if (nt.isNotEmpty) { nMin = _toMin(nt); break; }
    }
    if (nMin == 0) nMin = 300;
    return _nowMin >= pMin && _nowMin < nMin;
  }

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
    final fMin = prayerTimes != null && prayerTimes!.fajr.isNotEmpty
        ? _toMin(prayerTimes!.fajr).toDouble()
        : fajrDefault;
    final iMin = prayerTimes != null && prayerTimes!.isha.isNotEmpty
        ? _toMin(prayerTimes!.isha).toDouble()
        : ishaDefault;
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
        appBar: _buildAppBar(isDark),
        drawer: const AppDrawer(),
        body: isLoading
            ? _buildLoadingState(isDark)
            : RefreshIndicator(
                onRefresh: _getCurrentLocation,
                color: _kAccent,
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
  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.menu_rounded,
                color: Colors.white, size: 20),
          ),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: const Text(
        'مواقيت الصلاة',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          shadows: [Shadow(color: Colors.black26, blurRadius: 8)],
        ),
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton(
            icon: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.refresh_rounded,
                  color: Colors.white, size: 20),
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              _getCurrentLocation();
            },
          ),
        ),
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
                  : [_kPrimary, _kPrimaryMid],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
          ),
        ),
        Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedBuilder(
              animation: _shimmerCtrl,
              builder: (_, __) => Transform.rotate(
                angle: _shimmerCtrl.value * 2 * pi,
                child: Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _kAccent, width: 3),
                    gradient: SweepGradient(
                      colors: [_kAccent.withOpacity(0), _kAccent],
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
                    : [_kPrimary, _kPrimaryMid, _kPrimary],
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
                        prayerTimes?.date ?? '',
                      ),
                    ],
                  ),

                  const Spacer(),

                  // ── Next prayer big card ───────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                          color: _kAccent.withOpacity(0.3), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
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
                            color: _kAccent.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'الصلاة القادمة',
                            style: TextStyle(
                              color: _kAccentLight,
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
                                  colors: [_kAccentLight, _kAccent],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _kAccent.withOpacity(0.4),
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
                                color: _kAccentLight,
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
                                    color: Colors.white.withOpacity(0.1),
                                  ),
                                  FractionallySizedBox(
                                    widthFactor: progress,
                                    child: Container(
                                      height: 6,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [_kAccent, _kAccentLight],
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
                                      color: _kAccent, size: 13),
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
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.15), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _kAccentLight, size: 12),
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
      cardBg = _kPrimary;
    } else if (isNext) {
      cardBg = isDark
          ? _kAccent.withOpacity(0.1)
          : _kAccent.withOpacity(0.06);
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
            ? Border.all(color: _kAccent, width: 1.5)
            : Border.all(color: Colors.transparent, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: isCurrent
                ? _kPrimary.withOpacity(0.35)
                : Colors.black.withOpacity(isDark ? 0.2 : 0.05),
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
                        _kAccent.withOpacity(isDark ? 0.2 : 0.12),
                        _kAccent.withOpacity(isDark ? 0.1 : 0.06),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCurrent
                    ? Colors.white.withOpacity(0.2)
                    : _kAccent.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Icon(
              meta.icon,
              size: 20,
              color: isCurrent ? Colors.white : _kAccent,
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
                      _badge('الآن', Colors.white, _kPrimary),
                    if (isNext && !isCurrent)
                      _badge('قادمة', _kPrimary, _kAccent),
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
                  color: isCurrent ? Colors.white : _kAccent,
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
        color: bgColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: bgColor.withOpacity(0.3), width: 1),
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
      ..color = Colors.white.withOpacity(0.025)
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
    final dotPaint = Paint()..color = Colors.white.withOpacity(0.06);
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

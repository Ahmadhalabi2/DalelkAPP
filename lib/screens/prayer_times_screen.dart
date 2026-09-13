import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:hijri/hijri_calendar.dart';
import '../models/models.dart';
import '../services/prayer_times_api.dart';
import '../services/notification_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

const _kPrimary      = Color(0xFF1b4332);
const _kPrimaryLight = Color(0xFF2d6a4f);
const _kAccent       = Color(0xFFC5A059);

// ===== دالة التاريخ الهجري (مضمّنة مباشرة) =====
String _getHijriDate() {
  final now = HijriCalendar.now();
  const months = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الثاني',
    'جمادى الأولى', 'جمادى الثانية', 'رجب', 'شعبان',
    'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];
  return '${now.hDay} ${months[now.hMonth - 1]} ${now.hYear}هـ';
}

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  PrayerTime? prayerTimes;
  bool isLoading = true;
  bool useGps = false;
  Position? currentPosition;
  String cityName = 'جاري تحديد الموقع...';
  String countryName = '';

  final List<Map<String, dynamic>> prayers = [
    {'name': 'الفجر',   'key': 'fajr',    'icon': FontAwesomeIcons.cloudMoon},
    {'name': 'الشروق',  'key': 'sunrise',  'icon': FontAwesomeIcons.sun},
    {'name': 'الظهر',   'key': 'dhuhr',   'icon': FontAwesomeIcons.sun},
    {'name': 'العصر',   'key': 'asr',     'icon': FontAwesomeIcons.sun},
    {'name': 'المغرب',  'key': 'maghrib', 'icon': FontAwesomeIcons.moon},
    {'name': 'العشاء',  'key': 'isha',    'icon': FontAwesomeIcons.moon},
  ];

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async => _getCurrentLocation();

  Future<void> _getCurrentLocation() async {
    try {
      setState(() => isLoading = true);
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(children: [
              Icon(Icons.location_on, color: _kPrimary),
              SizedBox(width: 10),
              Text('موقعك الحالي', style: TextStyle(fontSize: 18)),
            ]),
            content: const Text(
              'نحتاج إلى إذن تحديد الموقع لعرض مواقيت الصلاة لمدينتك بدقة.',
              textAlign: TextAlign.right,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  permission = await Geolocator.requestPermission();
                  if (permission == LocationPermission.denied) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم رفض إذن الموقع')));
                    }
                    setState(() => isLoading = false);
                    return;
                  }
                  await _proceedWithLocation(permission);
                },
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: _kPrimary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('سماح',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('الرجاء تفعيل الموقع من الإعدادات')));
        }
        setState(() => isLoading = false);
        return;
      }

      await _proceedWithLocation(permission);
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ في تحديد الموقع: $e')));
      }
    }
  }

  Future<void> _proceedWithLocation(LocationPermission permission) async {
    try {
      setState(() => isLoading = true);
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      setState(() { currentPosition = position; useGps = true; });
      await _getCityName(position.latitude, position.longitude);
      await loadPrayerTimes();
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ في تحديد الموقع: $e')));
      }
    }
  }

  Future<void> _getCityName(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(seconds: 10));
      if (placemarks.isNotEmpty) {
        final place = placemarks[0];
        final city = place.locality ??
            place.subAdministrativeArea ??
            place.administrativeArea;
        final country = place.country ?? '';
        if (city != null || country.isNotEmpty) {
          setState(() {
            cityName    = city ?? 'موقعك الحالي';
            countryName = country;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint('Geocoding failed: $e');
    }

    // fallback بالإحداثيات
    if (lat >= 24 && lat <= 38 && lng >= 32 && lng <= 58) {
      if (lat > 34 && lng > 36)                              { cityName = 'دمشق';    countryName = 'سوريا'; }
      else if (lat > 29 && lat < 32 && lng > 34 && lng < 37){ cityName = 'عمّان';   countryName = 'الأردن'; }
      else if (lat > 29 && lng > 47 && lng < 57)             { cityName = 'الكويت';  countryName = 'الكويت'; }
      else if (lat > 22 && lng > 55 && lng < 58)             { cityName = 'دبي';     countryName = 'الإمارات'; }
      else if (lat > 29 && lng > 46 && lng < 52)             { cityName = 'الرياض';  countryName = 'السعودية'; }
      else if (lat > 29 && lat < 32 && lng > 30 && lng < 35) { cityName = 'القاهرة'; countryName = 'مصر'; }
      else if (lat > 29 && lat < 38 && lng > 38 && lng < 49) { cityName = 'بغداد';   countryName = 'العراق'; }
      else { cityName = 'موقعك الحالي'; countryName = ''; }
    } else {
      cityName = 'موقعك الحالي';
      countryName = '';
    }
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
    } catch (e) {
      await _loadCachedPrayerTimes();
    }
  }

  Future<void> _cachePrayerTimes(PrayerTime times) async {
    await NotificationService.cachePrayerTimes({
      'Fajr': times.fajr, 'Sunrise': times.sunrise,
      'Dhuhr': times.dhuhr, 'Asr': times.asr,
      'Maghrib': times.maghrib, 'Isha': times.isha,
    });
  }

  Future<void> _loadCachedPrayerTimes() async {
    final cached = await NotificationService.getCachedPrayerTimes();
    if (cached != null && cached.isNotEmpty) {
      final now = DateTime.now();
      final times = PrayerTime(
        fajr: cached['Fajr'] ?? '', sunrise: cached['Sunrise'] ?? '',
        dhuhr: cached['Dhuhr'] ?? '', asr: cached['Asr'] ?? '',
        maghrib: cached['Maghrib'] ?? '', isha: cached['Isha'] ?? '',
        date: '${now.day}/${now.month}/${now.year}',
      );
      setState(() { prayerTimes = times; isLoading = false; });
      await _schedulePrayerNotifications(times);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('تم تحميل المواقيت المخزنة (أوفلاين)')));
      }
    } else {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('لا تتوفر مواقيت مخزنة. يرجى الاتصال بالإنترنت')));
      }
    }
  }

  Future<void> _schedulePrayerNotifications(PrayerTime times) async {
    try {
      final now = DateTime.now();
      final map = <String, DateTime>{};
      if (times.fajr.isNotEmpty)    map['الفجر']   = _parseTime(times.fajr, now);
      if (times.dhuhr.isNotEmpty)   map['الظهر']   = _parseTime(times.dhuhr, now);
      if (times.asr.isNotEmpty)     map['العصر']   = _parseTime(times.asr, now);
      if (times.maghrib.isNotEmpty) map['المغرب']  = _parseTime(times.maghrib, now);
      if (times.isha.isNotEmpty)    map['العشاء']  = _parseTime(times.isha, now);
      await NotificationService.schedulePrayerNotifications(map);
    } catch (e) {
      debugPrint('Error scheduling notifications: $e');
    }
  }

  DateTime _parseTime(String t, DateTime date) {
    try {
      final p = t.split(':');
      return DateTime(date.year, date.month, date.day,
          int.parse(p[0]), int.parse(p[1]));
    } catch (_) { return date; }
  }

  String getPrayerTime(String key) {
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

  int _getNextPrayerIndex() {
    if (prayerTimes == null) return 0;
    final keys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    for (int i = 0; i < keys.length; i++) {
      final t = getPrayerTime(keys[i]);
      if (t.isNotEmpty && _toMin(t) > _nowMin) {
        return prayers.indexWhere((p) => p['key'] == keys[i]);
      }
    }
    return 0;
  }

  bool _isCurrentPrayer(int index) {
    if (prayerTimes == null) return false;
    final keys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final key = prayers[index]['key'] as String;
    if (key == 'sunrise') return false;
    final prayerIndex = keys.indexOf(key);
    if (prayerIndex == -1) return false;
    final pMin = _toMin(getPrayerTime(key));
    int nMin = 0;
    for (int i = prayerIndex + 1; i < keys.length; i++) {
      final nt = getPrayerTime(keys[i]);
      if (nt.isNotEmpty) { nMin = _toMin(nt); break; }
    }
    if (nMin == 0) nMin = 300;
    return _nowMin >= pMin && _nowMin < nMin;
  }

  String _getTimeRemaining() {
    if (prayerTimes == null) return '';
    final nIdx = _getNextPrayerIndex();
    final nt = getPrayerTime(prayers[nIdx]['key'] as String);
    if (nt.isEmpty) return '';
    final diff = _toMin(nt) > _nowMin
        ? _toMin(nt) - _nowMin
        : (24 * 60 - _nowMin) + _toMin(nt);
    final h = diff ~/ 60;
    final m = diff % 60;
    return h > 0 ? 'باقي $h ساعة و $m دقيقة' : 'باقي $m دقيقة';
  }

  // =========================================================
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor   = isDark ? const Color(0xFF121212) : const Color(0xFFF9F7F2);
    final cardColor = isDark ? const Color(0xFF2A2A2A) : Colors.white;
    final textMain  = isDark ? Colors.white            : const Color(0xFF1b4332);
    final textSub   = isDark ? Colors.grey[400]!       : Colors.grey[600]!;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text('مواقيت الصلاة',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: _kPrimary,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
              height: 1,
              color: isDark ? Colors.grey[800] : Colors.grey[300]),
        ),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh), onPressed: _getCurrentLocation),
        ],
      ),
      drawer: const AppDrawer(),
      body: isLoading
          ? Center(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: _kPrimary),
                    const SizedBox(height: 20),
                    Text('جاري تحديد موقعك...',
                        style: TextStyle(color: textSub)),
                  ]))
          : RefreshIndicator(
              onRefresh: _getCurrentLocation,
              color: _kPrimary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  const SizedBox(height: 10),

                  // ===== بطاقة الصلاة القادمة =====
                  if (prayerTimes != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_kPrimary, _kPrimaryLight],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                              color: _kPrimary.withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 10)),
                        ],
                      ),
                      child: Column(children: [
                        const Text('الصلاة القادمة',
                            style: TextStyle(color: Colors.white70,
                                fontSize: 16, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 10),
                        Row(mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                          const Icon(FontAwesomeIcons.personPraying,
                              color: _kAccent, size: 32),
                          const SizedBox(width: 15),
                          Text(
                              prayers[_getNextPrayerIndex()]['name'] as String,
                              style: const TextStyle(color: Colors.white,
                                  fontSize: 32, fontWeight: FontWeight.bold)),
                        ]),
                        const SizedBox(height: 15),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                          decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20)),
                          child: Row(mainAxisSize: MainAxisSize.min,
                              children: [
                            const Icon(Icons.timer, color: _kAccent, size: 20),
                            const SizedBox(width: 10),
                            Text(_getTimeRemaining(),
                                style: const TextStyle(color: Colors.white,
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                        const SizedBox(height: 10),
                        Text(
                            'الساعة: ${getPrayerTime(prayers[_getNextPrayerIndex()]['key'] as String)}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 14)),
                      ]),
                    ),

                  const SizedBox(height: 20),

                  // ===== بطاقة التاريخ والموقع =====
                  if (prayerTimes != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black
                                  .withOpacity(isDark ? 0.2 : 0.05),
                              blurRadius: 10),
                        ],
                      ),
                      child: Column(children: [
                        // التاريخ الهجري
                        Row(mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                          const Icon(FontAwesomeIcons.moon,
                              color: _kPrimary, size: 18),
                          const SizedBox(width: 8),
                          Text(_getHijriDate(),
                              style: TextStyle(color: textMain,
                                  fontSize: 14, fontWeight: FontWeight.bold)),
                        ]),
                        const SizedBox(height: 8),
                        Divider(color: isDark ? Colors.grey[700] : Colors.grey[200]),
                        const SizedBox(height: 8),
                        // التاريخ الميلادي
                        Row(mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                          const Icon(FontAwesomeIcons.calendarDays,
                              color: _kPrimary, size: 18),
                          const SizedBox(width: 8),
                          Text(prayerTimes!.date,
                              style: TextStyle(color: textMain, fontSize: 14)),
                        ]),
                        const SizedBox(height: 8),
                        Divider(color: isDark ? Colors.grey[700] : Colors.grey[200]),
                        const SizedBox(height: 8),
                        // الموقع
                        Row(mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                          const Icon(Icons.location_on,
                              color: _kAccent, size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              countryName.isNotEmpty
                                  ? '$cityName - $countryName'
                                  : cityName,
                              style: TextStyle(color: textMain,
                                  fontSize: 16, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ]),
                      ]),
                    ),

                  const SizedBox(height: 20),

                  // ===== قائمة الصلوات =====
                  ...prayers.asMap().entries.map((entry) {
                    final index  = entry.key;
                    final prayer = entry.value;
                    final isNext    = index == _getNextPrayerIndex();
                    final isCurrent = _isCurrentPrayer(index);

                    // ألوان البطاقة حسب الحالة والوضع
                    Color cardBg;
                    if (isCurrent) {
                      cardBg = _kPrimary;
                    } else if (isNext) {
                      cardBg = isDark
                          ? _kAccent.withOpacity(0.12)
                          : _kAccent.withOpacity(0.08);
                    } else {
                      cardBg = cardColor;
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 15),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: isNext && !isCurrent
                            ? Border.all(color: _kAccent, width: 2)
                            : null,
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black
                                  .withOpacity(isDark ? 0.2 : 0.05),
                              blurRadius: 15,
                              offset: const Offset(0, 5)),
                        ],
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Row(children: [
                        // أيقونة الصلاة
                        Container(
                          width: 60, height: 60,
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? Colors.white.withOpacity(0.2)
                                : _kAccent.withOpacity(
                                    isDark ? 0.15 : 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(prayer['icon'] as IconData,
                              color: isCurrent ? Colors.white : _kAccent,
                              size: 28),
                        ),
                        const SizedBox(width: 20),
                        // اسم الصلاة والوقت
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Text(prayer['name'] as String,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: isCurrent
                                          ? Colors.white
                                          : textMain,
                                    )),
                                if (isCurrent) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                    child: const Text('حالي',
                                        style: TextStyle(fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: _kPrimary)),
                                  ),
                                ],
                                if (isNext && !isCurrent) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                        color: _kAccent,
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                    child: const Text('قادمة',
                                        style: TextStyle(fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white)),
                                  ),
                                ],
                              ]),
                              const SizedBox(height: 5),
                              Text(
                                getPrayerTime(prayer['key'] as String),
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: isCurrent
                                      ? Colors.white
                                      : _kAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ]),
                    );
                  }),

                  const SizedBox(height: 20),
                ]),
              ),
            ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 4),
    );
  }
}

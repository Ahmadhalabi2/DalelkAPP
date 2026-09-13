import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../services/firebase_notification_service.dart';
import '../services/permission_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';
import '../data/daily_duaa_data.dart';

// ======= قائمة الآيات العشوائية =======
const List<Map<String, String>> _quranVerses = [
  {'text': '﴾ إِنَّا نَحْنُ نَزَّلْنَا الذِّكْرَ وَإِنَّا لَهُ لَحَافِظُونَ ﴿', 'ref': 'سورة الحجر - آية 9'},
  {'text': '﴾ وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ﴿', 'ref': 'سورة البقرة - آية 186'},
  {'text': '﴾ فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ﴿', 'ref': 'سورة الشرح - آية 5'},
  {'text': '﴾ وَمَنْ يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ ﴿', 'ref': 'سورة الطلاق - آية 3'},
  {'text': '﴾ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ ﴿', 'ref': 'سورة البقرة - آية 153'},
  {'text': '﴾ وَبَشِّرِ الصَّابِرِينَ ﴿', 'ref': 'سورة البقرة - آية 155'},
  {'text': '﴾ حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ ﴿', 'ref': 'سورة آل عمران - آية 173'},
  {'text': '﴾ وَهُوَ الْغَفُورُ الرَّحِيمُ ﴿', 'ref': 'سورة يونس - آية 107'},
  {'text': '﴾ يَا أَيُّهَا الَّذِينَ آمَنُوا اسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ﴿', 'ref': 'سورة البقرة - آية 153'},
  {'text': '﴾ وَلَذِكْرُ اللَّهِ أَكْبَرُ ﴿', 'ref': 'سورة العنكبوت - آية 45'},
  {'text': '﴾ إِنَّ اللَّهَ لَا يُضِيعُ أَجْرَ الْمُحْسِنِينَ ﴿', 'ref': 'سورة التوبة - آية 120'},
  {'text': '﴾ وَاللَّهُ خَيْرُ الرَّازِقِينَ ﴿', 'ref': 'سورة الجمعة - آية 11'},
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Map<String, String> _currentVerse;
  String _nextPrayerName = '';
  String _nextPrayerTime = '';
  String _timeRemaining = '';
  final Map<String, String> _prayerArabicNames = {
    'Fajr': 'الفجر',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  @override
  void initState() {
    super.initState();
    _currentVerse = _quranVerses[Random().nextInt(_quranVerses.length)];
    // كل المهام الثقيلة تعمل هنا بعد بناء الـ UI
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
    _loadNextPrayer();
  }

  /// يُشغَّل مرة واحدة بعد ظهور الـ HomeScreen
  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();

    // ─── 1. تهيئة الإشعارات (مرة واحدة) ───
    final notifInited = prefs.getBool('notif_service_inited') ?? false;
    if (!notifInited) {
      await NotificationService.init().catchError(
          (e) => debugPrint('Notification init failed: $e'));
      await prefs.setBool('notif_service_inited', true);
    }

    // ─── 2. طلب الأذونات (مرة واحدة فقط) ───
    final permsRequested = prefs.getBool('permissions_requested') ?? false;
    if (!permsRequested) {
      await NotificationService.requestPermissions().catchError(
          (e) => debugPrint('Permissions failed: $e'));
      await PermissionService.requestAllPermissions().catchError(
          (e) => debugPrint('All permissions failed: $e'));
      await prefs.setBool('permissions_requested', true);
    }

    // ─── 3. جدولة الإشعارات (مرة يومياً فقط) ───
    final today     = DateTime.now();
    final lastSched = prefs.getString('last_notif_scheduled') ?? '';
    final todayStr  = '${today.year}-${today.month}-${today.day}';

    if (lastSched != todayStr) {
      NotificationService.scheduleAllAzkarNotifications()
          .catchError((e) => debugPrint('Azkar schedule failed: $e'));
      NotificationService.scheduleCachedPrayerNotifications()
          .catchError((e) => debugPrint('Prayer schedule failed: $e'));
      NotificationService.scheduleNextFridayReminder()
          .catchError((e) => debugPrint('Friday schedule failed: $e'));
      await prefs.setString('last_notif_scheduled', todayStr);
    }

    // ─── 4. Firebase subscriptions (non-blocking) ───
    FirebaseNotificationService.subscribeToPrayerNotifications()
        .catchError((_) {});
    FirebaseNotificationService.subscribeToAzkarNotifications()
        .catchError((_) {});
  }

  Future<void> _loadNextPrayer() async {
    final cached = await NotificationService.getCachedPrayerTimes();
    if (cached == null || cached.isEmpty) return;

    final now = DateTime.now();
    final prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

    for (final key in prayers) {
      final timeStr = cached[key];
      if (timeStr == null || timeStr.isEmpty) continue;
      try {
        final parts = timeStr.split(':');
        final prayerDt = DateTime(now.year, now.month, now.day,
            int.parse(parts[0]), int.parse(parts[1]));
        if (prayerDt.isAfter(now)) {
          final diff = prayerDt.difference(now);
          final h = diff.inHours;
          final m = diff.inMinutes.remainder(60);
          if (mounted) {
            setState(() {
              _nextPrayerName = _prayerArabicNames[key] ?? key;
              _nextPrayerTime = timeStr.substring(0, 5);
              _timeRemaining = h > 0 ? 'باقي $h س و$m د' : 'باقي $m دقيقة';
            });
          }
          return;
        }
      } catch (_) {}
    }
    // إذا فاتت كل الصلوات، اعرض الفجر من الغد
    final fajrStr = cached['Fajr'];
    if (fajrStr != null && fajrStr.isNotEmpty && mounted) {
      setState(() {
        _nextPrayerName = 'الفجر';
        _nextPrayerTime = fajrStr.substring(0, 5);
        _timeRemaining = 'غداً';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('دليلك',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: const Color(0xFF1b4332),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
              color: isDark ? Colors.grey[800] : Colors.grey[300], height: 1),
        ),
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero Section
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1b4332), Color(0xFF081c15)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(50),
                  bottomRight: Radius.circular(50),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(40, 40, 40, 30),
              child: Column(
                children: [
                  const Text(
                    'بسم الله الرحمن الرحيم',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 30,
                      color: Color(0xFFC5A059),
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'تطبيقك الإسلامي الشامل للقرآن الكريم والأذكار',
                    style: TextStyle(color: Colors.white70, fontSize: 15),
                    textAlign: TextAlign.center,
                  ),
                  // ===== بطاقة الصلاة القادمة =====
                  if (_nextPrayerName.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: const Color(0xFFC5A059).withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('الصلاة القادمة',
                                  style: TextStyle(
                                      color: Colors.white60, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(
                                _nextPrayerName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _nextPrayerTime,
                                style: const TextStyle(
                                  color: Color(0xFFC5A059),
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _timeRemaining,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Quran Verse Card (عشوائية)
            GestureDetector(
              onTap: () {
                setState(() {
                  _currentVerse = _quranVerses[Random().nextInt(_quranVerses.length)];
                });
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: const Border(
                    right: BorderSide(color: Color(0xFFC5A059), width: 5),
                    left: BorderSide(color: Color(0xFFC5A059), width: 5),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.07),
                      blurRadius: 25,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      _currentVerse['text']!,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 19,
                        color: isDark
                            ? Colors.white
                            : const Color(0xFF1b4332),
                        height: 2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currentVerse['ref']!,
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'اضغط لآية جديدة',
                      style: TextStyle(
                          color: Color(0xFFC5A059),
                          fontSize: 11,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),

            // ===== دعاء اليوم =====
            _buildDailyDuaaCard(isDark),

            // Features Grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _buildFeatureCard(context, 'القرآن الكريم',
                      'اقرأ القرآن الكريم كاملاً',
                      FontAwesomeIcons.bookQuran, '/quran'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'المسبحة',
                      'سبّح الله بمسبحة رقمية',
                      FontAwesomeIcons.circleNotch, '/masbaha'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'الأذكار',
                      'أذكار الصباح والمساء',
                      FontAwesomeIcons.handsPraying, '/azkar'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'أوقات الصلاة',
                      'معرفة مواقيت الصلاة',
                      FontAwesomeIcons.clock, '/prayer-times'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'الأدعية',
                      'مجموعة من الأدعية النبوية',
                      FontAwesomeIcons.moon, '/duaa'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'أسماء الله الحسنى',
                      'تعرّف على أسماء الله الـ99',
                      FontAwesomeIcons.star, '/asma-allah'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'اتجاه القبلة',
                      'حدّد اتجاه القبلة بدقة',
                      FontAwesomeIcons.locationArrow, '/qibla'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'المناسبات الإسلامية',
                      'تقويم الأحداث والمناسبات الدينية',
                      FontAwesomeIcons.calendarDays, '/islamic-calendar'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'اختبار إسلامي',
                      'اختبر معلوماتك الإسلامية',
                      FontAwesomeIcons.circleQuestion, '/quiz'),
                  const SizedBox(height: 15),
                  _buildFeatureCard(context, 'تتبع الختمات',
                      'تابع قراءتك وأكمل ختمتك',
                      FontAwesomeIcons.bookOpen, '/quran-tracker'),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 2),
    );
  }

  Widget _buildDailyDuaaCard(bool isDark) {
    final duaa = getTodayDuaa();
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/duaa'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2000) : const Color(0xFFFFF8E7),
          borderRadius: BorderRadius.circular(20),
          border: const Border(
            right: BorderSide(color: Color(0xFFC5A059), width: 5),
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.wb_sunny_outlined,
                  color: Color(0xFFC5A059), size: 18),
              const SizedBox(width: 8),
              Text('دعاء اليوم',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isDark ? const Color(0xFFC5A059) : const Color(0xFF8B6914))),
            ]),
            const SizedBox(height: 10),
            Text(
              duaa['text']!,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 17,
                height: 1.9,
                color: isDark ? Colors.white : const Color(0xFF1a1a1a),
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '— ${duaa['ref']}',
                style: const TextStyle(
                    color: Color(0xFFC5A059),
                    fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard(BuildContext context, String title, String desc,
      IconData icon, String route) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFC5A059).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 26, color: const Color(0xFFC5A059)),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1b4332),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      desc,
                      style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey[400] : Colors.grey),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios,
                  size: 16,
                  color: isDark ? Colors.grey[500] : Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

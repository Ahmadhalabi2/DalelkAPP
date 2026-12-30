import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../services/firebase_notification_service.dart';
import '../services/permission_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';
import '../data/daily_duaa_data.dart';

// ─────────────────────────────────────────────
//  Constants
// ─────────────────────────────────────────────
const _kPrimary    = Color(0xFF1b4332);
const _kAccent     = Color(0xFFC5A059);
const _kAccentLight = Color(0xFFE8C87A);

const List<Map<String, String>> _quranVerses = [
  {'text': '﴾ إِنَّا نَحْنُ نَزَّلْنَا الذِّكْرَ وَإِنَّا لَهُ لَحَافِظُونَ ﴿', 'ref': 'الحجر : ٩'},
  {'text': '﴾ وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ﴿',              'ref': 'البقرة : ١٨٦'},
  {'text': '﴾ فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ﴿',                                 'ref': 'الشرح : ٥'},
  {'text': '﴾ وَمَنْ يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ ﴿',              'ref': 'الطلاق : ٣'},
  {'text': '﴾ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ ﴿',                               'ref': 'البقرة : ١٥٣'},
  {'text': '﴾ حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ ﴿',                          'ref': 'آل عمران : ١٧٣'},
  {'text': '﴾ وَهُوَ الْغَفُورُ الرَّحِيمُ ﴿',                                   'ref': 'يونس : ١٠٧'},
  {'text': '﴾ وَلَذِكْرُ اللَّهِ أَكْبَرُ ﴿',                                    'ref': 'العنكبوت : ٤٥'},
  {'text': '﴾ إِنَّ اللَّهَ لَا يُضِيعُ أَجْرَ الْمُحْسِنِينَ ﴿',               'ref': 'التوبة : ١٢٠'},
  {'text': '﴾ وَاللَّهُ خَيْرُ الرَّازِقِينَ ﴿',                                 'ref': 'الجمعة : ١١'},
  {'text': '﴾ رَبِّ زِدْنِي عِلْمًا ﴿',                                           'ref': 'طه : ١١٤'},
  {'text': '﴾ وَقُل رَّبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا ﴿',          'ref': 'الإسراء : ٢٤'},
];

// ─────────────────────────────────────────────
//  Feature definitions
// ─────────────────────────────────────────────
class _Feature {
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final List<Color> colors;
  const _Feature(this.title, this.subtitle, this.icon, this.route, this.colors);
}

const _features = [
  _Feature('القرآن الكريم',       'قراءة وتلاوة',      FontAwesomeIcons.bookQuran,       '/quran',            [Color(0xFF1b4332), Color(0xFF2d6a4f)]),
  _Feature('أوقات الصلاة',       'مواقيت دقيقة',      FontAwesomeIcons.clock,           '/prayer-times',     [Color(0xFF0d3b6e), Color(0xFF1565c0)]),
  _Feature('الأذكار',            'صباح ومساء',         FontAwesomeIcons.handsPraying,    '/azkar',            [Color(0xFF4a1a6e), Color(0xFF7b1fa2)]),
  _Feature('المسبحة',            'تسبيح رقمي',        FontAwesomeIcons.circleNotch,     '/masbaha',          [Color(0xFF5d2906), Color(0xFFbf360c)]),
  _Feature('اتجاه القبلة',       'بوصلة ذكية',        FontAwesomeIcons.locationArrow,   '/qibla',            [Color(0xFF006064), Color(0xFF00838f)]),
  _Feature('أسماء الله الحسنى',  'الأسماء الـ٩٩',     FontAwesomeIcons.star,            '/asma-allah',       [Color(0xFF880e4f), Color(0xFFc2185b)]),
  _Feature('الأدعية',            'أدعية مأثورة',      FontAwesomeIcons.moon,            '/duaa',             [Color(0xFF1a237e), Color(0xFF283593)]),
  _Feature('اختبار إسلامي',      'تحدِّ نفسك',        FontAwesomeIcons.circleQuestion,  '/quiz',             [Color(0xFF33691e), Color(0xFF558b2f)]),
  _Feature('تتبع الختمات',       'سجّل قراءتك',       FontAwesomeIcons.bookOpen,        '/quran-tracker',    [Color(0xFF37474f), Color(0xFF546e7a)]),
  _Feature('المناسبات',          'التقويم الهجري',    FontAwesomeIcons.calendarDays,    '/islamic-calendar', [Color(0xFF4e342e), Color(0xFF6d4c41)]),
];

// ─────────────────────────────────────────────
//  Screen
// ─────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {

  // verse
  late Map<String, String> _currentVerse;
  bool _verseAnimating = false;

  // prayer
  String _nextPrayerName = '';
  String _nextPrayerTime = '';
  String _timeRemaining  = '';
  Timer? _clockTimer;

  // animations
  late AnimationController _pulseCtrl;
  late Animation<double>    _pulseAnim;

  // scroll for parallax hero
  final ScrollController _scrollCtrl = ScrollController();
  double _scrollOffset = 0;

  final Map<String, String> _prayerArabicNames = {
    'Fajr':    'الفجر',
    'Dhuhr':   'الظهر',
    'Asr':     'العصر',
    'Maghrib': 'المغرب',
    'Isha':    'العشاء',
  };

  @override
  void initState() {
    super.initState();
    _currentVerse = _quranVerses[Random().nextInt(_quranVerses.length)];

    // pulse animation for the prayer card dot
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    // parallax listener
    _scrollCtrl.addListener(() {
      if (mounted) setState(() => _scrollOffset = _scrollCtrl.offset);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
    _loadNextPrayer();

    // refresh countdown every minute
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) _loadNextPrayer();
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _pulseCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();

    final notifInited = prefs.getBool('notif_service_inited') ?? false;
    if (!notifInited) {
      await NotificationService.init()
          .catchError((e) { debugPrint('Notification init failed: $e'); });
      await prefs.setBool('notif_service_inited', true);
    }

    final permsRequested = prefs.getBool('permissions_requested') ?? false;
    if (!permsRequested) {
      await NotificationService.requestPermissions()
          .catchError((e) { debugPrint('Permissions failed: $e'); return false; });
      await PermissionService.requestAllPermissions()
          .catchError((e) { debugPrint('All permissions failed: $e'); return false; });
      await prefs.setBool('permissions_requested', true);
    }

    final today    = DateTime.now();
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

    FirebaseNotificationService.subscribeToPrayerNotifications()
        .catchError((_) {});
    FirebaseNotificationService.subscribeToAzkarNotifications()
        .catchError((_) {});
  }

  Future<void> _loadNextPrayer() async {
    final cached = await NotificationService.getCachedPrayerTimes();
    if (cached == null || cached.isEmpty) return;
    final now     = DateTime.now();
    final prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
    for (final key in prayers) {
      final timeStr = cached[key];
      if (timeStr == null || timeStr.isEmpty) continue;
      try {
        final parts    = timeStr.split(':');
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
              _timeRemaining  = h > 0 ? '$h س $m د' : '$m دقيقة';
            });
          }
          return;
        }
      } catch (_) {}
    }
    final fajrStr = cached['Fajr'];
    if (fajrStr != null && fajrStr.isNotEmpty && mounted) {
      setState(() {
        _nextPrayerName = 'الفجر';
        _nextPrayerTime = fajrStr.substring(0, 5);
        _timeRemaining  = 'غداً';
      });
    }
  }

  void _changeVerse() async {
    if (_verseAnimating) return;
    HapticFeedback.lightImpact();
    setState(() => _verseAnimating = true);
    await Future.delayed(const Duration(milliseconds: 180));
    if (mounted) {
      setState(() {
        _currentVerse    = _quranVerses[Random().nextInt(_quranVerses.length)];
        _verseAnimating  = false;
      });
    }
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(isDark),
      drawer: const AppDrawer(),
      body: CustomScrollView(
        controller: _scrollCtrl,
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Hero ──
          SliverToBoxAdapter(child: _buildHero(isDark, size)),

          // ── Verse card ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverToBoxAdapter(
              child: _buildVerseCard(isDark),
            ),
          ),

          // ── Daily duaa ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(
              child: _buildDailyDuaaCard(isDark),
            ),
          ),

          // ── Section label ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
            sliver: SliverToBoxAdapter(
              child: _sectionLabel('استكشف التطبيق', isDark),
            ),
          ),

          // ── Features grid ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _buildFeatureTile(ctx, _features[i], isDark),
                childCount: _features.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.15,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 2),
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
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(isDark ? 0.08 : 0.25),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Colors.white.withOpacity(0.2), width: 1),
            ),
            child: const Icon(Icons.menu_rounded,
                color: Colors.white, size: 20),
          ),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: const Text(
        'دليلك',
        style: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 26,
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
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(isDark ? 0.08 : 0.25),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: Colors.white.withOpacity(0.2), width: 1),
              ),
              child: const Icon(Icons.search_rounded,
                  color: Colors.white, size: 20),
            ),
            onPressed: () =>
                Navigator.pushNamed(context, '/quran-search'),
          ),
        ),
      ],
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Hero  (parallax)
  // ─────────────────────────────────────────────
  Widget _buildHero(bool isDark, Size size) {
    final parallax = (_scrollOffset * 0.4).clamp(0.0, 80.0);

    return Stack(
      children: [
        // background gradient container
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft:  Radius.circular(44),
            bottomRight: Radius.circular(44),
          ),
          child: Transform.translate(
            offset: Offset(0, -parallax),
            child: Container(
              width: double.infinity,
              height: size.height * 0.46 + parallax,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          const Color(0xFF0a2218),
                          const Color(0xFF1b4332),
                          const Color(0xFF0a2218),
                        ]
                      : [
                          const Color(0xFF1b4332),
                          const Color(0xFF2d6a4f),
                          const Color(0xFF1b4332),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: CustomPaint(
                painter: _HeroPatternPainter(),
              ),
            ),
          ),
        ),

        // content
        SizedBox(
          height: size.height * 0.46,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Bismillah
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                            color: _kAccent.withOpacity(0.35), width: 1),
                        bottom: BorderSide(
                            color: _kAccent.withOpacity(0.35), width: 1),
                      ),
                    ),
                    child: const Text(
                      'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 20,
                        color: _kAccentLight,
                        letterSpacing: 1,
                        height: 1.8,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Prayer card
                  if (_nextPrayerName.isNotEmpty)
                    _buildPrayerHeroCard()
                  else
                    _buildPrayerHeroCardEmpty(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrayerHeroCard() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/prayer-times'),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
              color: _kAccent.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // animated dot + icon
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, __) => Transform.scale(
                    scale: _pulseAnim.value,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [_kAccent, _kAccentLight],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _kAccent.withOpacity(0.45),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        FontAwesomeIcons.personPraying,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: _kAccentLight,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),

            const SizedBox(width: 18),

            // prayer name + time
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'الصلاة القادمة',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _nextPrayerName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),

            // time + remaining
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _nextPrayerTime,
                  style: const TextStyle(
                    color: _kAccentLight,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    height: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer_outlined,
                          color: Colors.white70, size: 11),
                      const SizedBox(width: 4),
                      Text(
                        _timeRemaining,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrayerHeroCardEmpty() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/prayer-times'),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
              color: _kAccent.withOpacity(0.3), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(FontAwesomeIcons.locationDot,
                color: _kAccentLight, size: 20),
            const SizedBox(width: 12),
            const Text(
              'اضغط لمعرفة أوقات الصلاة',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Verse Card
  // ─────────────────────────────────────────────
  Widget _buildVerseCard(bool isDark) {
    return GestureDetector(
      onTap: _changeVerse,
      child: AnimatedOpacity(
        opacity: _verseAnimating ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 180),
        child: Container(
          margin: const EdgeInsets.only(top: 20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: _kPrimary.withOpacity(isDark ? 0.15 : 0.08),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              // decorative corner pattern
              Positioned(
                top: 0, right: 0,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(28)),
                  child: SizedBox(
                    width: 80,
                    height: 80,
                    child: CustomPaint(
                      painter: _CornerOrnamentPainter(isDark),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0, left: 0,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(28)),
                  child: SizedBox(
                    width: 80,
                    height: 80,
                    child: CustomPaint(
                      painter: _CornerOrnamentPainter(isDark),
                    ),
                  ),
                ),
              ),

              // content
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: Column(
                  children: [
                    // label
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 28,
                          height: 1.5,
                          color: _kAccent.withOpacity(0.4),
                        ),
                        const SizedBox(width: 10),
                        const Icon(FontAwesomeIcons.bookQuran,
                            color: _kAccent, size: 13),
                        const SizedBox(width: 8),
                        Text(
                          'آية كريمة',
                          style: TextStyle(
                            color: _kAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 28,
                          height: 1.5,
                          color: _kAccent.withOpacity(0.4),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // verse text
                    Text(
                      _currentVerse['text']!,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 22,
                        height: 1.95,
                        color: isDark ? Colors.white : const Color(0xFF1a1a1a),
                        shadows: isDark
                            ? [
                                Shadow(
                                    color:
                                        _kAccent.withOpacity(0.1),
                                    blurRadius: 8),
                              ]
                            : null,
                      ),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                    ),

                    const SizedBox(height: 14),

                    // ref
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: _kPrimary.withOpacity(isDark ? 0.25 : 0.07),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _currentVerse['ref']!,
                        style: TextStyle(
                          color: isDark ? _kAccentLight : _kPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // tap hint
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.touch_app_rounded,
                            color: Colors.grey, size: 14),
                        const SizedBox(width: 5),
                        Text(
                          'اضغط لآية جديدة',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Daily Duaa Card
  // ─────────────────────────────────────────────
  Widget _buildDailyDuaaCard(bool isDark) {
    final duaa = getTodayDuaa();
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/duaa'),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF2A1E00), const Color(0xFF1A1500)]
                : [const Color(0xFFFFF8E1), const Color(0xFFFFF3CD)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _kAccent.withOpacity(isDark ? 0.3 : 0.25),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: _kAccent.withOpacity(isDark ? 0.08 : 0.1),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _kAccent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.wb_sunny_rounded,
                        color: _kAccent, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'دعاء اليوم',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: isDark
                          ? _kAccentLight
                          : const Color(0xFF8B5E00),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kAccent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'عرض المزيد',
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? _kAccentLight : const Color(0xFF8B5E00),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              Container(
                margin: const EdgeInsets.symmetric(vertical: 14),
                height: 1,
                color: _kAccent.withOpacity(0.15),
              ),

              // duaa text
              Text(
                duaa['text']!,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 19,
                  height: 2.0,
                  color: isDark ? Colors.white : const Color(0xFF1a1200),
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 10),

              // source
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '— ${duaa['ref']}',
                  style: const TextStyle(
                    color: _kAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Section label
  // ─────────────────────────────────────────────
  Widget _sectionLabel(String text, bool isDark) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_kAccent, _kAccentLight],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          text,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : const Color(0xFF1a1a1a),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  //  Feature tile
  // ─────────────────────────────────────────────
  Widget _buildFeatureTile(
      BuildContext context, _Feature f, bool isDark) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.pushNamed(context, f.route);
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              f.colors[0].withOpacity(isDark ? 0.85 : 1.0),
              f.colors[1].withOpacity(isDark ? 0.85 : 1.0),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: f.colors[0].withOpacity(0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            // subtle pattern overlay
            Positioned(
              right: -18,
              top: -18,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.06),
                ),
              ),
            ),
            Positioned(
              left: -10,
              bottom: -20,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.04),
                ),
              ),
            ),

            // content
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // icon badge
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(f.icon,
                        color: Colors.white, size: 20),
                  ),

                  const Spacer(),

                  // title
                  Text(
                    f.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 3),

                  // subtitle
                  Text(
                    f.subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Painters
// ─────────────────────────────────────────────

/// Subtle geometric pattern for the hero background
class _HeroPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // concentric arcs bottom-right
    for (int i = 1; i <= 6; i++) {
      canvas.drawCircle(
        Offset(size.width * 0.9, size.height * 0.9),
        i * 55.0,
        paint,
      );
    }

    // diagonal lines top-left
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..strokeWidth = 1;
    for (int i = 0; i < 8; i++) {
      final d = i * 40.0;
      canvas.drawLine(
          Offset(0, d), Offset(d, 0), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

/// Small corner ornament on verse card
class _CornerOrnamentPainter extends CustomPainter {
  final bool isDark;
  _CornerOrnamentPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC5A059).withOpacity(isDark ? 0.12 : 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(
          Offset(size.width, 0), i * 22.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

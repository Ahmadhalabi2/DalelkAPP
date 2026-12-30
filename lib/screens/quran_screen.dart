import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

// ─────────────────────────────────────────────
//  Constants
// ─────────────────────────────────────────────
const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFD4AF37);
const _kAccentL    = Color(0xFFE8C87A);
const _kMecca      = Color(0xFF8B4513);
const _kMadina     = Color(0xFF1565C0);

// ─────────────────────────────────────────────
//  Search helpers
// ─────────────────────────────────────────────
String _normalizeArabic(String text) {
  text = text.replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  text = text.replaceAll(RegExp(r'[أإآ]'), 'ا');
  text = text.replaceAll('ة', 'ه');
  text = text.replaceAll('ى', 'ي');
  return text.trim();
}

// ─────────────────────────────────────────────
//  Search Delegate
// ─────────────────────────────────────────────
class SurahSearchDelegate extends SearchDelegate<Surah?> {
  final List<Surah> surahs;
  SurahSearchDelegate(this.surahs);

  @override
  String get searchFieldLabel => 'بحث في سور القرآن الكريم...';

  @override
  ThemeData appBarTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: _kPrimary,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        hintStyle: TextStyle(color: Colors.white60),
        border: InputBorder.none,
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.clear_rounded, color: Colors.white70),
            onPressed: () { query = ''; showSuggestions(context); },
          ),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => _buildList(context);
  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final q        = _normalizeArabic(query.toLowerCase());
    final results  = q.isEmpty
        ? surahs
        : surahs.where((s) =>
            _normalizeArabic(s.name).contains(q) ||
            s.englishName.toLowerCase().contains(q)).toList();

    if (results.isEmpty) {
      return Container(
        color: isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
        child: Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.search_off_rounded, size: 60, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('لم يتم العثور على نتائج',
                style: TextStyle(fontSize: 17,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontFamily: 'Amiri')),
          ]),
        ),
      );
    }

    return Container(
      color: isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        itemCount: results.length,
        itemBuilder: (ctx, i) {
          final s = results[i];
          return _SurahSearchCard(
            surah: s, isDark: isDark,
            onTap: () {
              close(ctx, s);
              Navigator.pushNamed(ctx, '/quran/${s.number}');
            },
          );
        },
      ),
    );
  }
}

class _SurahSearchCard extends StatelessWidget {
  final Surah surah;
  final bool isDark;
  final VoidCallback onTap;
  const _SurahSearchCard(
      {required this.surah, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isMeccan = surah.revelationType == 'Meccan';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.06),
              blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(children: [
          // number badge
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [_kPrimary, _kPrimaryMid],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(child: Text('${surah.number}',
                style: const TextStyle(color: Colors.white,
                    fontWeight: FontWeight.bold, fontSize: 15))),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(surah.name, style: TextStyle(fontFamily: 'UthmanicHafs',
                fontSize: 20, fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF1A1A2E))),
            const SizedBox(height: 2),
            Text('${surah.englishName} • ${surah.numberOfAyahs} آية',
                style: TextStyle(fontSize: 12,
                    color: isDark ? Colors.grey[500] : Colors.grey[500])),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isMeccan
                  ? _kMecca.withOpacity(0.1)
                  : _kMadina.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(isMeccan ? 'مكية' : 'مدنية',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                    color: isMeccan ? _kMecca : _kMadina)),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  QuranScreen
// ─────────────────────────────────────────────
class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen>
    with SingleTickerProviderStateMixin {
  List<Surah> surahs   = [];
  bool        isLoading = true;
  late TabController _tabCtrl;
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _scrollCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    loadSurahs();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> loadSurahs() async {
    try {
      final data = await QuranApi.getAllSurahs();
      setState(() { surahs = data; isLoading = false; });
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('خطأ في تحميل البيانات'),
            backgroundColor: Colors.red[700],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  Future<void> _goToBookmark() async {
    final prefs     = await SharedPreferences.getInstance();
    final lastPage  = prefs.getInt('last_quran_page') ??
        prefs.getInt('quran_bookmark_page');
    if (lastPage != null && mounted) {
      Navigator.pushNamed(context, '/quran/page/$lastPage');
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('لا توجد علامة مرجعية بعد'),
        backgroundColor: _kPrimary,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
      ));
    }
  }

  void _navigateToJuzStart(int juz) {
    Navigator.pushNamed(
        context, '/quran/page/${QuranApi.getJuzStartPage(juz)}');
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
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
        bottomNavigationBar: const BottomNavBar(currentIndex: 0),
        body: isLoading
            ? _buildLoading(isDark)
            : RefreshIndicator(
                onRefresh: loadSurahs,
                color: _kAccent,
                backgroundColor:
                    isDark ? const Color(0xFF1E1E1E) : Colors.white,
                child: NestedScrollView(
                  controller: _scrollCtrl,
                  physics: const BouncingScrollPhysics(),
                  headerSliverBuilder: (ctx, _) => [
                    _buildSliverAppBar(isDark, size),
                    SliverToBoxAdapter(
                        child: _buildTabBar(isDark)),
                  ],
                  body: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _SurahListView(
                          surahs: surahs, isDark: isDark),
                      _JuzListView(
                          isDark: isDark,
                          onTap: _navigateToJuzStart),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Loading
  // ─────────────────────────────────────────────
  Widget _buildLoading(bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      child: Column(children: [
        // gradient header strip
        Container(
          height: 220,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF0a2218), _kPrimary]
                  : [_kPrimary, _kPrimaryMid],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft:  Radius.circular(36),
              bottomRight: Radius.circular(36),
            ),
          ),
        ),
        const Spacer(),
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _kPrimary.withOpacity(0.08),
            border: Border.all(color: _kAccent.withOpacity(0.4), width: 1.5),
          ),
          child: const Center(
            child: CircularProgressIndicator(
                color: _kAccent, strokeWidth: 2.5),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'جاري تحميل القرآن الكريم...',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 18,
            color: isDark ? Colors.white70 : _kPrimary,
          ),
        ),
        const Spacer(),
      ]),
    );
  }

  // ─────────────────────────────────────────────
  //  SliverAppBar
  // ─────────────────────────────────────────────
  Widget _buildSliverAppBar(bool isDark, Size size) {
    return SliverAppBar(
      expandedHeight: 220,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: _kPrimary,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.menu_rounded,
                color: Colors.white, size: 20),
          ),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      actions: [
        // bookmark
        IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.bookmark_rounded,
                color: _kAccent, size: 20),
          ),
          onPressed: _goToBookmark,
        ),
        // verse search
        IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.manage_search_rounded,
                color: Colors.white, size: 20),
          ),
          onPressed: () =>
              Navigator.pushNamed(context, '/quran-search'),
        ),
        // surah search
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.search_rounded,
                  color: Colors.white, size: 20),
            ),
            onPressed: () => showSearch(
                context: context,
                delegate: SurahSearchDelegate(surahs)),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: true,
        titlePadding: const EdgeInsets.only(bottom: 16),
        title: const Text(
          'القرآن الكريم',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
            shadows: [Shadow(color: Colors.black26, blurRadius: 8)],
          ),
        ),
        background: Stack(fit: StackFit.expand, children: [
          // gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF0a2218), _kPrimary, const Color(0xFF0a2218)]
                    : [_kPrimary, _kPrimaryMid, _kPrimary],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
          ),
          // pattern
          CustomPaint(painter: _QuranBgPainter()),
          // mosque icon
          Positioned(
            right: 20, top: 50,
            child: Opacity(
              opacity: 0.18,
              child: ShaderMask(
                shaderCallback: (b) => LinearGradient(
                  colors: [_kAccent, _kAccentL],
                ).createShader(b),
                child: const Icon(Icons.mosque_rounded,
                    size: 130, color: Colors.white),
              ),
            ),
          ),
          // golden divider line
          Positioned(
            bottom: 55, left: 40, right: 40,
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent,
                  _kAccent.withOpacity(0.7),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Tab bar
  // ─────────────────────────────────────────────
  Widget _buildTabBar(bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.07),
            blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: TabBar(
        controller: _tabCtrl,
        labelColor: Colors.white,
        unselectedLabelColor:
            isDark ? Colors.grey[500] : Colors.grey[600],
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
              colors: [_kPrimary, _kPrimaryMid]),
          boxShadow: [
            BoxShadow(
              color: _kPrimary.withOpacity(0.3),
              blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold, fontSize: 17),
        unselectedLabelStyle: const TextStyle(
            fontFamily: 'Amiri', fontSize: 16),
        tabs: const [
          Tab(child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.menu_book_rounded, size: 18),
                SizedBox(width: 7),
                Text('السور'),
              ])),
          Tab(child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.auto_stories_rounded, size: 18),
                SizedBox(width: 7),
                Text('الأجزاء'),
              ])),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Surah list
// ─────────────────────────────────────────────
class _SurahListView extends StatelessWidget {
  final List<Surah> surahs;
  final bool isDark;
  const _SurahListView({required this.surahs, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      physics: const BouncingScrollPhysics(),
      itemCount: surahs.length,
      itemBuilder: (ctx, i) {
        final s = surahs[i];
        return _SurahCard(surah: s, isDark: isDark,
            onTap: () =>
                Navigator.pushNamed(ctx, '/quran/${s.number}'));
      },
    );
  }
}

class _SurahCard extends StatelessWidget {
  final Surah surah;
  final bool isDark;
  final VoidCallback onTap;
  const _SurahCard(
      {required this.surah, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isMeccan = surah.revelationType == 'Meccan';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.055),
            blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () { HapticFeedback.selectionClick(); onTap(); },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            child: Row(children: [
              // number diamond badge
              _NumberBadge(number: surah.number),

              const SizedBox(width: 14),

              // info
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(surah.name,
                    style: TextStyle(fontFamily: 'UthmanicHafs',
                        fontSize: 21, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1A1A2E))),
                const SizedBox(height: 3),
                Row(children: [
                  Text(surah.englishName,
                      style: TextStyle(fontSize: 12,
                          color: isDark ? Colors.grey[500] : Colors.grey[500])),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(width: 3, height: 3,
                        decoration: BoxDecoration(
                            color: _kAccent.withOpacity(0.6),
                            shape: BoxShape.circle)),
                  ),
                  Text('${surah.numberOfAyahs} آية',
                      style: TextStyle(fontSize: 12,
                          color: isDark ? Colors.grey[500] : Colors.grey[500])),
                ]),
              ])),

              // mecca/madina badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isMeccan
                      ? _kMecca.withOpacity(0.08)
                      : _kMadina.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isMeccan
                        ? _kMecca.withOpacity(0.2)
                        : _kMadina.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                    isMeccan
                        ? Icons.location_city_rounded
                        : Icons.location_on_rounded,
                    size: 14,
                    color: isMeccan ? _kMecca : _kMadina),
                  const SizedBox(height: 2),
                  Text(isMeccan ? 'مكية' : 'مدنية',
                      style: TextStyle(fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isMeccan ? _kMecca : _kMadina)),
                ]),
              ),

              const SizedBox(width: 10),

              Icon(Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: isDark ? Colors.grey[600] : Colors.grey[400]),
            ]),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Number badge
// ─────────────────────────────────────────────
class _NumberBadge extends StatelessWidget {
  final int number;
  const _NumberBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46, height: 46,
      child: Stack(alignment: Alignment.center, children: [
        // octagon via CustomPaint
        CustomPaint(
          painter: _OctagonPainter(),
          size: const Size(46, 46),
        ),
        Text('$number',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
              fontFamily: 'Cairo',
            )),
      ]),
    );
  }
}

class _OctagonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2 - 1;
    const sides = 8;
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final angle = (2 * pi * i / sides) - pi / sides;
      final x = cx + r * cos(angle);
      final y = cy + r * sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [_kPrimary, _kPrimaryMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill,
    );

    // gold border
    canvas.drawPath(
      path,
      Paint()
        ..color = _kAccent.withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ─────────────────────────────────────────────
//  Juz list
// ─────────────────────────────────────────────
class _JuzListView extends StatelessWidget {
  final bool isDark;
  final void Function(int) onTap;
  const _JuzListView({required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.1,
      ),
      itemCount: 30,
      itemBuilder: (ctx, i) {
        final juz = i + 1;
        return _JuzTile(juz: juz, isDark: isDark,
            onTap: () { HapticFeedback.selectionClick(); onTap(juz); });
      },
    );
  }
}

class _JuzTile extends StatelessWidget {
  final int juz;
  final bool isDark;
  final VoidCallback onTap;
  const _JuzTile(
      {required this.juz, required this.isDark, required this.onTap});

  static const List<List<Color>> _gradients = [
    [Color(0xFF1b4332), Color(0xFF2d6a4f)],
    [Color(0xFF0d3b6e), Color(0xFF1565c0)],
    [Color(0xFF4a1a6e), Color(0xFF7b1fa2)],
    [Color(0xFF5d2906), Color(0xFFbf360c)],
    [Color(0xFF006064), Color(0xFF00838f)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _gradients[(juz - 1) % _gradients.length];
    final startPage = QuranApi.getJuzStartPage(juz);
    final endPage = juz < 30
        ? QuranApi.getJuzStartPage(juz + 1) - 1
        : 604;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: colors[0].withOpacity(0.35),
              blurRadius: 14, offset: const Offset(0, 5)),
          ],
        ),
        child: Stack(children: [
          // background circles
          Positioned(right: -16, top: -16,
              child: Container(width: 80, height: 80,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.07)))),
          Positioned(left: -10, bottom: -18,
              child: Container(width: 60, height: 60,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.04)))),

          // content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // juz number circle
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: _kAccent.withOpacity(0.5), width: 1.5),
                  ),
                  child: Center(child: Text('$juz',
                      style: const TextStyle(color: Colors.white,
                          fontWeight: FontWeight.w900, fontSize: 18,
                          fontFamily: 'Cairo'))),
                ),

                Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('الجزء $juz',
                      style: const TextStyle(color: Colors.white,
                          fontWeight: FontWeight.w800, fontSize: 16,
                          fontFamily: 'Amiri')),
                  const SizedBox(height: 2),
                  Text('ص $startPage – $endPage',
                      style: TextStyle(color: Colors.white.withOpacity(0.65),
                          fontSize: 11)),
                ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Painters
// ─────────────────────────────────────────────
class _QuranBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // diagonal lines
    for (double i = -size.height; i < size.width + size.height; i += 28) {
      canvas.drawLine(Offset(i, 0), Offset(i + size.height, size.height), paint);
    }

    // concentric arcs bottom-right
    final arc = Paint()
      ..color = _kAccent.withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(
          Offset(size.width, size.height), i * 55.0, arc);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// AyahShareCard is defined in share_service.dart

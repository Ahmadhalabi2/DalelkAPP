import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

// --- ألوان ثابتة لا تتغير بالوضع (gradient headers) ---
const _kPrimaryDark  = Color(0xFF1b4332);
const _kPrimaryLight = Color(0xFF2d6a4f);
const _kAccent       = Color(0xFFD4AF37);
const _kAccentLight  = Color(0xFFE8C547);
const _kMecca        = Color(0xFF8B4513);
const _kMadina       = Color(0xFF1565C0);

// --- 1. تطبيع النص العربي للبحث ---
String normalizeArabic(String text) {
  text = text.replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  text = text.replaceAll(RegExp(r'[أإآ]'), 'ا');
  text = text.replaceAll('ة', 'ه');
  text = text.replaceAll('ى', 'ي');
  return text.trim();
}

// --- 2. Search Delegate ---
class SurahSearchDelegate extends SearchDelegate<Surah?> {
  final List<Surah> surahs;
  SurahSearchDelegate(this.surahs);

  @override
  String get searchFieldLabel => 'بحث في القرآن الكريم...';

  @override
  ThemeData appBarTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: _kPrimaryDark,
        elevation: 0,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        hintStyle: TextStyle(color: Colors.white70),
        border: InputBorder.none,
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.clear, color: Colors.white),
            onPressed: () { query = ''; showSuggestions(context); },
          ),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => _buildSearchResults(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildSearchResults(context);

  Widget _buildSearchResults(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cleanQuery = normalizeArabic(query.toLowerCase());
    final suggestions = cleanQuery.isEmpty
        ? surahs
        : surahs.where((s) =>
            normalizeArabic(s.name).contains(cleanQuery) ||
            s.englishName.toLowerCase().contains(cleanQuery)).toList();

    if (suggestions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('لم يتم العثور على نتائج',
                style: TextStyle(fontSize: 18,
                    color: isDark ? Colors.grey[300] : Colors.grey[600],
                    fontFamily: 'Amiri')),
          ],
        ),
      );
    }

    return Container(
      color: isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          final surah = suggestions[index];
          return _SearchResultCard(
            surah: surah,
            isDark: isDark,
            onTap: () {
              close(context, surah);
              Navigator.pushNamed(context, '/quran/${surah.number}');
            },
          );
        },
      ),
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  final Surah surah;
  final bool isDark;
  final VoidCallback onTap;

  const _SearchResultCard({
    required this.surah,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        onTap: onTap,
        leading: Container(
          width: 50, height: 50,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_kPrimaryDark, _kPrimaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text('${surah.number}',
                style: const TextStyle(color: Colors.white,
                    fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ),
        title: Text(surah.name,
            style: TextStyle(
                fontFamily: 'UthmanicHafs', fontSize: 20,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF1A1A2E))),
        subtitle: Text('${surah.englishName} • ${surah.numberOfAyahs} آية',
            style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey[400] : const Color(0xFF6B7280))),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: surah.revelationType == 'Meccan'
                ? _kMecca.withOpacity(0.12)
                : _kMadina.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            surah.revelationType == 'Meccan' ? 'مكية' : 'مدنية',
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600,
                color: surah.revelationType == 'Meccan' ? _kMecca : _kMadina),
          ),
        ),
      ),
    );
  }
}

// --- 3. Main Quran Screen ---
class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen>
    with SingleTickerProviderStateMixin {
  List<Surah> surahs = [];
  bool isLoading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadSurahs();
  }

  Future<void> loadSurahs() async {
    try {
      final data = await QuranApi.getAllSurahs();
      setState(() { surahs = data; isLoading = false; });
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خطأ في تحميل البيانات'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _goToBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    final lastPage = prefs.getInt('last_quran_page') ??
        prefs.getInt('quran_bookmark_page');
    if (lastPage != null && mounted) {
      Navigator.pushNamed(context, '/quran/page/$lastPage');
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا توجد علامة مرجعية محفوظة بعد',
              style: TextStyle(fontFamily: 'Amiri')),
          backgroundColor: _kPrimaryLight,
        ),
      );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _navigateToJuzStart(int juz) {
    final pageNumber = QuranApi.getJuzStartPage(juz);
    Navigator.pushNamed(context, '/quran/page/$pageNumber');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
      body: isLoading
          ? _buildLoadingState(isDark)
          : RefreshIndicator(
              onRefresh: loadSurahs,
              color: _kPrimaryDark,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _buildAppBar(),
                  SliverToBoxAdapter(child: _buildTabBar(isDark)),
                  SliverFillRemaining(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildSurahsList(isDark),
                        _buildJuzList(isDark),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      drawer: const AppDrawer(),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildLoadingState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: _kPrimaryDark.withOpacity(0.2),
                    blurRadius: 20, spreadRadius: 5),
              ],
            ),
            child: const CircularProgressIndicator(
                color: _kPrimaryDark, strokeWidth: 3),
          ),
          const SizedBox(height: 24),
          Text('جاري تحميل السور...',
              style: TextStyle(
                  fontFamily: 'Amiri', fontSize: 18,
                  color: isDark ? Colors.white : const Color(0xFF1A1A2E))),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200.0,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: _kPrimaryDark,
      actions: [
        Container(
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12)),
          child: IconButton(
            icon: const Icon(Icons.bookmark_rounded, color: _kAccent),
            onPressed: _goToBookmark,
          ),
        ),
        Container(
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12)),
          child: IconButton(
            icon: const Icon(Icons.manage_search_rounded, color: Colors.white),
            tooltip: 'بحث في الآيات',
            onPressed: () => Navigator.pushNamed(context, '/quran-search'),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(left: 8),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12)),
          child: IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () => showSearch(
                context: context,
                delegate: SurahSearchDelegate(surahs)),
          ),
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: true,
        title: const Text('القرآن الكريم',
            style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold,
                fontSize: 22, color: Colors.white)),
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kPrimaryDark, _kPrimaryLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            Positioned.fill(child: CustomPaint(painter: _IslamicPatternPainter())),
            Positioned(
              right: 20, top: 60,
              child: ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: [_kAccent.withOpacity(0.8), _kAccentLight.withOpacity(0.4)],
                ).createShader(bounds),
                child: const Icon(Icons.mosque, size: 120, color: Colors.white),
              ),
            ),
            Positioned(
              bottom: 60, left: 0, right: 0,
              child: Container(
                height: 3,
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Colors.transparent,
                    _kAccent.withOpacity(0.8),
                    Colors.transparent,
                  ]),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.08),
              blurRadius: 15, offset: const Offset(0, 5)),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: Colors.white,
        unselectedLabelColor: isDark ? Colors.grey[400] : _kPrimaryDark,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
              colors: [_kPrimaryDark, _kPrimaryLight]),
        ),
        labelStyle: const TextStyle(
            fontFamily: 'Amiri', fontWeight: FontWeight.bold, fontSize: 18),
        unselectedLabelStyle: const TextStyle(
            fontFamily: 'Amiri', fontWeight: FontWeight.w600, fontSize: 17),
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.all(6),
        tabs: const [
          Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center,
              children: [Icon(Icons.menu_book_rounded, size: 20),
                SizedBox(width: 8), Text('السور')])),
          Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center,
              children: [Icon(Icons.auto_stories_rounded, size: 20),
                SizedBox(width: 8), Text('الأجزاء')])),
        ],
      ),
    );
  }

  Widget _buildSurahsList(bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      itemCount: surahs.length,
      itemBuilder: (context, index) {
        final surah = surahs[index];
        return _SurahCard(
          surah: surah,
          isDark: isDark,
          onTap: () => Navigator.pushNamed(context, '/quran/${surah.number}'),
        );
      },
    );
  }

  Widget _buildJuzList(bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      itemCount: 30,
      itemBuilder: (context, index) {
        final juzNumber = index + 1;
        return _JuzCard(
          juzNumber: juzNumber,
          isDark: isDark,
          onTap: () => _navigateToJuzStart(juzNumber),
        );
      },
    );
  }
}

// --- بطاقة السورة ---
class _SurahCard extends StatelessWidget {
  final Surah surah;
  final bool isDark;
  final VoidCallback onTap;

  const _SurahCard({required this.surah, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isMeccan = surah.revelationType == 'Meccan';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06),
              blurRadius: 15, offset: const Offset(0, 5)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // رقم السورة
                Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [_kPrimaryDark, _kPrimaryLight],
                        begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(
                        color: _kPrimaryDark.withOpacity(0.3),
                        blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(
                          border: Border.all(
                              color: _kAccent.withOpacity(0.5), width: 1.5),
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    Text('${surah.number}',
                        style: const TextStyle(color: Colors.white,
                            fontWeight: FontWeight.bold, fontSize: 16)),
                  ]),
                ),
                const SizedBox(width: 16),
                // معلومات السورة
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(surah.name,
                          style: TextStyle(
                              fontFamily: 'UthmanicHafs', fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF1A1A2E))),
                      const SizedBox(height: 4),
                      Row(children: [
                        Text(surah.englishName,
                            style: TextStyle(fontSize: 13,
                                color: isDark ? Colors.grey[400] : const Color(0xFF6B7280))),
                        const SizedBox(width: 12),
                        Container(width: 4, height: 4,
                            decoration: BoxDecoration(
                                color: _kAccent, borderRadius: BorderRadius.circular(2))),
                        const SizedBox(width: 8),
                        Text('${surah.numberOfAyahs} آية',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                                color: isDark ? Colors.grey[400] : const Color(0xFF6B7280))),
                      ]),
                    ],
                  ),
                ),
                // مكية/مدنية
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isMeccan ? _kMecca.withOpacity(0.1) : _kMadina.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    Icon(isMeccan ? Icons.location_city : Icons.location_on,
                        size: 16,
                        color: isMeccan ? _kMecca : _kMadina),
                    const SizedBox(height: 2),
                    Text(isMeccan ? 'مكية' : 'مدنية',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                            color: isMeccan ? _kMecca : _kMadina)),
                  ]),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                      color: _kPrimaryDark.withOpacity(isDark ? 0.25 : 0.08),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.arrow_forward_ios_rounded,
                      size: 14, color: _kPrimaryDark),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- بطاقة الجزء ---
class _JuzCard extends StatelessWidget {
  final int juzNumber;
  final bool isDark;
  final VoidCallback onTap;

  const _JuzCard({required this.juzNumber, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.06),
              blurRadius: 15, offset: const Offset(0, 5)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // رقم الجزء
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [_kAccent, _kAccentLight],
                        begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: _kAccent.withOpacity(0.4),
                        blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(
                          border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    Text('$juzNumber',
                        style: const TextStyle(color: Colors.white,
                            fontWeight: FontWeight.bold, fontSize: 22,
                            shadows: [Shadow(color: Colors.black26,
                                offset: Offset(1, 1), blurRadius: 2)])),
                  ]),
                ),
                const SizedBox(width: 16),
                // معلومات الجزء
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الجزء $juzNumber',
                          style: TextStyle(
                              fontFamily: 'Amiri', fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF1A1A2E))),
                      const SizedBox(height: 4),
                      Text(_getJuzDescription(juzNumber),
                          style: TextStyle(fontSize: 13,
                              color: isDark ? Colors.grey[400] : const Color(0xFF6B7280))),
                    ],
                  ),
                ),
                // رقم الصفحة
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      color: _kAccent.withOpacity(isDark ? 0.15 : 0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Column(children: [
                    const Icon(Icons.menu_book_rounded, size: 18, color: _kAccent),
                    const SizedBox(height: 2),
                    Text('ص ${QuranApi.getJuzStartPage(juzNumber)}',
                        style: const TextStyle(fontSize: 11,
                            fontWeight: FontWeight.w600, color: _kAccent)),
                  ]),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                      color: _kPrimaryDark.withOpacity(isDark ? 0.25 : 0.08),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.arrow_forward_ios_rounded,
                      size: 14, color: _kPrimaryDark),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getJuzDescription(int juz) {
    if (juz == 1)  return 'سورة الفاتحة - سورة البقرة';
    if (juz == 30) return 'سورة النبأ - سورة الناس';
    final startPage = QuranApi.getJuzStartPage(juz);
    final endPage   = QuranApi.getJuzStartPage(juz + 1) - 1;
    return 'صفحات $startPage - $endPage';
  }
}

// --- Islamic Pattern Painter ---
class _IslamicPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _kAccent.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const spacing = 30.0;
    for (var i = -size.height; i < size.width + size.height; i += spacing) {
      canvas.drawLine(Offset(i, 0), Offset(i + size.height, size.height), paint);
      canvas.drawLine(Offset(i + spacing / 2, 0),
          Offset(i + spacing / 2 + size.height, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

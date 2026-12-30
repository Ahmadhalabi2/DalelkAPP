import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../services/quran_audio_service.dart';
import '../services/share_service.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/quran_audio_player.dart';

// ─────────────────────────────────────────────
//  Constants
// ─────────────────────────────────────────────
const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFD4AF37);
const _kAccentL    = Color(0xFFE8C87A);

// ─────────────────────────────────────────────
//  Screen
// ─────────────────────────────────────────────
class SurahDetailScreen extends StatefulWidget {
  final int? surahNumber;
  final int? pageNumber;
  const SurahDetailScreen({super.key, this.surahNumber, this.pageNumber});

  @override
  State<SurahDetailScreen> createState() => _SurahDetailScreenState();
}

class _SurahDetailScreenState extends State<SurahDetailScreen>
    with SingleTickerProviderStateMixin {

  final PageController _pageCtrl = PageController();
  Map<int, List<Ayah>> pagesAyahs = {};
  Map<int, String>     surahNames = {};
  bool  isLoading     = true;
  int   currentPage   = 1;
  int?  previousJuz;
  int?  bookmarkedPage;
  bool  _nightMode    = false;
  int   _surahAyahCount = 0;
  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;
  final GlobalKey _shareKey = GlobalKey();
  static const _bookmarkKey = 'last_quran_page';

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _loadBookmark();
    loadData();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ─── Bookmark ────────────────────────────────
  Future<void> _loadBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => bookmarkedPage = prefs.getInt(_bookmarkKey));
  }

  Future<void> _toggleBookmark() async {
    HapticFeedback.lightImpact();
    final prefs = await SharedPreferences.getInstance();
    if (bookmarkedPage == currentPage) {
      await prefs.remove(_bookmarkKey);
      setState(() => bookmarkedPage = null);
    } else {
      await prefs.setInt(_bookmarkKey, currentPage);
      setState(() => bookmarkedPage = currentPage);
    }
  }

  // ─── Data loading ─────────────────────────────
  Future<void> loadData() async {
    try {
      final allPages    = await QuranApi.getAllPagesAyahs();
      final cleanRegex  = RegExp(r'[\u0660-\u0669\u06f0-\u06f90-9﴿﴾]');
      final fullPages   = <int, List<Ayah>>{};

      for (final entry in allPages.entries) {
        final pageNum  = entry.key;
        final ayahs    = List<Ayah>.from(entry.value);

        for (int i = 0; i < ayahs.length; i++) {
          if (ayahs[i].surahName != null) {
            surahNames[ayahs[i].surahNumber] = ayahs[i].surahName!;
          }
          String text = ayahs[i].text;
          if (ayahs[i].numberInSurah == 1 &&
              ayahs[i].surahNumber != 1 &&
              ayahs[i].surahNumber != 9) {
            if (text.contains('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ')) {
              text = text
                  .replaceFirst('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ', '')
                  .trim();
            } else if (text.length > 38) {
              text = text.substring(38).trim();
            }
          }
          text = text.replaceAll(cleanRegex, '').trim();
          ayahs[i] = ayahs[i].copyWith(text: text);
        }
        fullPages[pageNum] = ayahs;
      }

      // determine start page
      int startPage = 1;
      if (widget.pageNumber != null) {
        startPage = widget.pageNumber!;
      } else if (widget.surahNumber != null) {
        outer:
        for (final entry in fullPages.entries) {
          for (final a in entry.value) {
            if (a.surahNumber == widget.surahNumber) {
              startPage = entry.key;
              break outer;
            }
          }
        }
      }

      final initAyahs = fullPages[startPage];
      if (initAyahs != null && initAyahs.isNotEmpty) {
        previousJuz = initAyahs.first.juzNumber;
      }

      // count ayahs for surah (for audio)
      if (widget.surahNumber != null) {
        int maxAyah = 0;
        for (final page in fullPages.values) {
          for (final a in page) {
            if (a.surahNumber == widget.surahNumber &&
                a.numberInSurah > maxAyah) {
              maxAyah = a.numberInSurah;
            }
          }
        }
        _surahAyahCount = maxAyah;
      }

      if (mounted) {
        setState(() {
          pagesAyahs  = fullPages;
          currentPage = startPage;
          isLoading   = false;
        });
        _fadeCtrl.forward();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pageCtrl.hasClients) _pageCtrl.jumpToPage(startPage - 1);
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ─── Page helpers ─────────────────────────────
  String _getSurahName() {
    final ayahs = pagesAyahs[currentPage];
    if (ayahs != null && ayahs.isNotEmpty) {
      return 'سورة ${surahNames[ayahs.first.surahNumber] ?? ''}';
    }
    return '';
  }

  int _getJuz() {
    final ayahs = pagesAyahs[currentPage];
    if (ayahs != null && ayahs.isNotEmpty) return ayahs.first.juzNumber;
    return 1;
  }

  int _getJuzForPage(int p) {
    final a = pagesAyahs[p];
    return (a != null && a.isNotEmpty) ? a.first.juzNumber : 1;
  }

  void _onPageChanged(int idx) {
    if (!mounted) return;
    final page   = idx + 1;
    final newJuz = _getJuzForPage(page);
    if (previousJuz != null && newJuz != previousJuz) {
      _showJuzDialog(newJuz);
    }
    previousJuz = newJuz;
    setState(() => currentPage = page);
    _fadeCtrl
      ..reset()
      ..forward();
  }

  void _showJuzDialog(int newJuz) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_kPrimary, _kPrimaryMid],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: _kPrimary.withOpacity(0.5),
                  blurRadius: 24, spreadRadius: 2),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_stories_rounded,
                  color: _kAccent, size: 38),
            ),
            const SizedBox(height: 18),
            const Text('الجزء الجديد',
                style: TextStyle(fontFamily: 'Amiri', fontSize: 24,
                    fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              decoration: BoxDecoration(
                  color: _kAccent, borderRadius: BorderRadius.circular(30)),
              child: Text('الجزء $newJuz',
                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 32,
                      fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ]),
        ),
      ),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    });
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // color scheme
    final effectiveDark = isDark || _nightMode;
    final pageBg   = _nightMode ? const Color(0xFF080808)
        : (isDark ? const Color(0xFF141414) : const Color(0xFFFFFDF5));
    final textColor = _nightMode ? const Color(0xFFD4AF37)
        : (isDark ? const Color(0xFFEEEEEE) : const Color(0xFF1A1A2E));
    final borderClr = _nightMode ? _kAccent.withOpacity(0.12)
        : (isDark ? Colors.grey.withOpacity(0.12) : _kAccent.withOpacity(0.18));
    final bannerBg  = _nightMode ? const Color(0xFF1A1200)
        : (isDark ? const Color(0xFF2A2000) : const Color(0xFFF5E6C8));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            effectiveDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: pageBg,
        body: SafeArea(
          child: Column(children: [
            // AppBar
            _buildAppBar(isDark, effectiveDark),

            // Page view
            Expanded(
              child: isLoading
                  ? _buildLoading()
                  : FadeTransition(
                      opacity: _fadeAnim,
                      child: PageView.builder(
                        controller: _pageCtrl,
                        reverse: true,
                        itemCount: 604,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (_, idx) {
                          final p     = idx + 1;
                          final ayahs = pagesAyahs[p];
                          return ayahs != null
                              ? _buildPage(p, ayahs, pageBg,
                                  textColor, borderClr, bannerBg,
                                  effectiveDark)
                              : const Center(child: CircularProgressIndicator(
                                  color: _kAccent));
                        },
                      ),
                    ),
            ),

            // Bottom navigator bar
            _buildPageIndicator(isDark, effectiveDark),
          ]),
        ),
        bottomNavigationBar: const BottomNavBar(currentIndex: 0),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  AppBar
  // ─────────────────────────────────────────────
  Widget _buildAppBar(bool isDark, bool effectiveDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_kPrimary, _kPrimaryMid],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: _kPrimary.withOpacity(0.35),
              blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Stack(children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: CustomPaint(painter: _AppBarPatternPainter()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(children: [
            // back
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
              onPressed: () => Navigator.of(context).pop(),
            ),

            // title
            Expanded(child: Column(mainAxisSize: MainAxisSize.min,
                children: [
              Text(_getSurahName(),
                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 19,
                      fontWeight: FontWeight.bold, color: Colors.white),
                  textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
              Text('الجزء ${_getJuz()}',
                  style: const TextStyle(fontFamily: 'Amiri',
                      fontSize: 11, color: _kAccentL)),
            ])),

            // night mode
            _AppBarBtn(
              icon: _nightMode
                  ? Icons.light_mode_rounded
                  : Icons.nightlight_rounded,
              color: _nightMode ? _kAccent : Colors.white70,
              onTap: () => setState(() => _nightMode = !_nightMode),
            ),

            // audio
            if (_surahAyahCount > 0) _buildAudioBtn(),

            // share
            _AppBarBtn(
              icon: Icons.share_rounded,
              color: Colors.white70,
              onTap: () => _shareCurrentPage(isDark),
            ),

            // bookmark
            _AppBarBtn(
              icon: bookmarkedPage == currentPage
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: bookmarkedPage == currentPage
                  ? _kAccent
                  : Colors.white,
              size: 24,
              onTap: _toggleBookmark,
            ),

            // page number
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Text('$currentPage',
                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 14,
                      fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _buildAudioBtn() {
    final audio    = context.watch<QuranAudioService>();
    final isActive = audio.isPlaying &&
        audio.currentSurah == (widget.surahNumber ?? 0);
    return GestureDetector(
      onTap: _showAudioSheet,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Stack(clipBehavior: Clip.none, children: [
          Icon(
            isActive
                ? Icons.pause_circle_filled_rounded
                : Icons.play_circle_filled_rounded,
            color: isActive ? _kAccent : Colors.white70,
            size: 26,
          ),
          if (isActive)
            Positioned(
              top: -2, right: -2,
              child: Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                  color: Colors.greenAccent,
                  shape: BoxShape.circle,
                  border: Border.all(color: _kPrimary, width: 1.5),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  void _showAudioSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuranAudioPlayer(
        surahNumber: widget.surahNumber ?? 1,
        ayahCount:   _surahAyahCount,
        currentAyah: pagesAyahs[currentPage]?.first.numberInSurah ?? 1,
      ),
    );
  }

  Future<void> _shareCurrentPage(bool isDark) async {
    final ayahs = pagesAyahs[currentPage];
    if (ayahs == null || ayahs.isEmpty) return;
    final first = ayahs.first;
    final name  = surahNames[first.surahNumber] ?? '';

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          RepaintBoundary(
            key: _shareKey,
            child: AyahShareCard(
              ayahText:   first.text,
              surahName:  name,
              ayahNumber: first.numberInSurah,
            ),
          ),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await ShareService.shareWidget(
                  repaintKey: _shareKey,
                  text: '${first.text}\n\nسورة $name • آية ${first.numberInSurah}\n\nمن تطبيق دليلك',
                );
              },
              icon: const Icon(Icons.share_rounded),
              label: const Text('مشاركة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
              ),
            ),
            const SizedBox(width: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء',
                  style: TextStyle(color: Colors.white60)),
            ),
          ]),
        ]),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Loading
  // ─────────────────────────────────────────────
  Widget _buildLoading() {
    return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 64, height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _kPrimary.withOpacity(0.08),
          border: Border.all(color: _kAccent.withOpacity(0.3), width: 1.5),
        ),
        child: const Center(
          child: CircularProgressIndicator(
              color: _kAccent, strokeWidth: 2.5)),
      ),
      const SizedBox(height: 20),
      const Text('جاري تحميل الصفحة...',
          style: TextStyle(fontFamily: 'Amiri', color: Colors.grey,
              fontSize: 16)),
    ]));
  }

  // ─────────────────────────────────────────────
  //  Quran page
  // ─────────────────────────────────────────────
  Widget _buildPage(int pageNum, List<Ayah> ayahs, Color pageBg,
      Color textColor, Color borderClr, Color bannerBg, bool isDark) {
    final isCentered = pageNum <= 2;

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      decoration: BoxDecoration(
        color: pageBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderClr, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(children: [
          // top golden line
          Positioned(top: 0, left: 0, right: 0,
              child: Container(height: 3,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_kPrimary, _kAccent, _kPrimary],
                    ),
                  ))),

          Column(children: [
            const SizedBox(height: 3),

            // page content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text.rich(
                      TextSpan(
                        children: _buildSpans(
                            ayahs, isCentered, textColor, bannerBg, isDark),
                      ),
                      textAlign: isCentered
                          ? TextAlign.center
                          : TextAlign.justify,
                      style: TextStyle(
                        fontFamily: 'UthmanicHafs',
                        fontSize: 20.5,
                        height: 1.75,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // page number footer
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                _goldDot(),
                const SizedBox(width: 10),
                Text('$pageNum',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isDark ? _kAccentL : _kPrimary,
                    )),
                const SizedBox(width: 10),
                _goldDot(),
              ]),
            ),
          ]),

          // bookmark ribbon
          if (bookmarkedPage == pageNum)
            Positioned(
              top: 0, right: 22,
              child: CustomPaint(
                painter: _BookmarkRibbonPainter(color: _kAccent),
                size: const Size(22, 38),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _goldDot() => Container(
        width: 4, height: 4,
        decoration: BoxDecoration(
          color: _kAccent.withOpacity(0.5),
          shape: BoxShape.circle,
        ),
      );

  List<InlineSpan> _buildSpans(List<Ayah> ayahs, bool isCentered,
      Color textColor, Color bannerBg, bool isDark) {
    final spans = <InlineSpan>[];
    int? lastSurahId;

    for (final ayah in ayahs) {
      if (lastSurahId != ayah.surahNumber) {
        lastSurahId = ayah.surahNumber;
        if (ayah.numberInSurah == 1) {
          spans.add(WidgetSpan(
            child: _SurahBanner(
              name: surahNames[ayah.surahNumber] ?? '',
              bannerBg: bannerBg, isDark: isDark,
            ),
          ));
          if (ayah.surahNumber != 1 && ayah.surahNumber != 9) {
            spans.add(WidgetSpan(
              child: Container(
                width: double.infinity, alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
                  style: TextStyle(fontFamily: 'UthmanicHafs',
                      fontWeight: FontWeight.bold,
                      fontSize: 22, color: textColor),
                  textAlign: TextAlign.center,
                ),
              ),
            ));
          }
        }
      }
      spans.add(TextSpan(text: ayah.text));
      spans.add(TextSpan(
        text: ' \uFD3F${ayah.numberInSurah}\uFD3E ',
        style: TextStyle(
          color: _kAccent,
          fontSize: 16,
          fontFamily: 'UthmanicHafs',
        ),
      ));
    }
    return spans;
  }

  // ─────────────────────────────────────────────
  //  Page indicator / navigator
  // ─────────────────────────────────────────────
  Widget _buildPageIndicator(bool isDark, bool effectiveDark) {
    final bg = effectiveDark
        ? const Color(0xFF1A1A1A)
        : Colors.white;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(effectiveDark ? 0.3 : 0.08),
            blurRadius: 14, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // next page
          _PageNavBtn(
            icon: Icons.chevron_right_rounded,
            isDark: effectiveDark,
            enabled: currentPage < 604,
            onTap: () => _pageCtrl.nextPage(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOut),
          ),

          // current info
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$currentPage / ٦٠٤',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: effectiveDark ? Colors.white : const Color(0xFF1A1A2E),
                )),
            Text('الجزء ${_getJuz()}',
                style: const TextStyle(
                    color: _kAccent, fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ]),

          // prev page
          _PageNavBtn(
            icon: Icons.chevron_left_rounded,
            isDark: effectiveDark,
            enabled: currentPage > 1,
            onTap: () => _pageCtrl.previousPage(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOut),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Small helpers
// ─────────────────────────────────────────────
class _AppBarBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback onTap;
  const _AppBarBtn({
    required this.icon, required this.color,
    this.size = 22, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, color: color, size: size),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _PageNavBtn extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final bool enabled;
  final VoidCallback onTap;
  const _PageNavBtn({
    required this.icon, required this.isDark,
    required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: enabled
              ? _kPrimary.withOpacity(isDark ? 0.25 : 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon,
          color: enabled
              ? (isDark ? Colors.white : _kPrimary)
              : Colors.grey[400],
          size: 26),
      ),
    );
  }
}

class _SurahBanner extends StatelessWidget {
  final String name;
  final Color bannerBg;
  final bool isDark;
  const _SurahBanner(
      {required this.name, required this.bannerBg, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: bannerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: _kAccent.withOpacity(isDark ? 0.2 : 0.3), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 20, height: 1,
              color: _kAccent.withOpacity(0.4)),
          const SizedBox(width: 10),
          Text('سورة $name',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Amiri', fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? _kAccentL : _kPrimary)),
          const SizedBox(width: 10),
          Container(width: 20, height: 1,
              color: _kAccent.withOpacity(0.4)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Painters
// ─────────────────────────────────────────────
class _BookmarkRibbonPainter extends CustomPainter {
  final Color color;
  _BookmarkRibbonPainter({required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(0, size.height)
      ..lineTo(size.width / 2, size.height * 0.72)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }
  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

class _AppBarPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.035)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (double i = -size.height; i < size.width + size.height; i += 20) {
      canvas.drawLine(
          Offset(i, 0), Offset(i + size.height, size.height), paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

extension AyahExtension on Ayah {
  Ayah copyWith({String? text}) => Ayah(
        number:        number,
        text:          text ?? this.text,
        numberInSurah: numberInSurah,
        surahNumber:   surahNumber,
        juzNumber:     juzNumber,
        hizbNumber:    hizbNumber,
        pageNumber:    pageNumber,
        surahName:     surahName,
      );
}

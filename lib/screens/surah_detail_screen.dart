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

// ألوان ثابتة (gradient headers - لا تتغير بالوضع)
const _kPrimary      = Color(0xFF1b4332);
const _kPrimaryLight = Color(0xFF2d6a4f);
const _kAccent       = Color(0xFFD4AF37);

class SurahDetailScreen extends StatefulWidget {
  final int? surahNumber;
  final int? pageNumber;

  const SurahDetailScreen({super.key, this.surahNumber, this.pageNumber});

  @override
  State<SurahDetailScreen> createState() => _SurahDetailScreenState();
}

class _SurahDetailScreenState extends State<SurahDetailScreen>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  Map<int, List<Ayah>> pagesAyahs = {};
  Map<int, String> surahNames = {};
  bool isLoading = true;
  int currentPage = 1;
  int? previousJuz;
  int? bookmarkedPage;
  bool _nightMode = false;          // وضع القراءة الليلي
  int  _surahAyahCount = 0;         // عدد آيات السورة للمشغّل
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final GlobalKey _shareKey = GlobalKey(); // مفتاح التقاط الصورة

  static const String bookmarkKey = 'last_quran_page';

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(
        duration: const Duration(milliseconds: 400), vsync: this);
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeOut));
    loadData();
    _loadBookmark();
  }

  Future<void> _loadBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => bookmarkedPage = prefs.getInt(bookmarkKey));
  }

  Future<void> _toggleBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    if (bookmarkedPage == currentPage) {
      await prefs.remove(bookmarkKey);
      setState(() => bookmarkedPage = null);
    } else {
      await prefs.setInt(bookmarkKey, currentPage);
      setState(() => bookmarkedPage = currentPage);
    }
  }

  Future<void> loadData() async {
    try {
      final allPages = await QuranApi.getAllPagesAyahs();
      Map<int, List<Ayah>> fullQuranPages = {};
      final RegExp cleanRegex = RegExp(r'[\u0660-\u0669\u06f0-\u06f90-9﴿﴾]');

      for (var entry in allPages.entries) {
        int pageNum = entry.key;
        List<Ayah> ayahsInPage = List.from(entry.value);

        for (int i = 0; i < ayahsInPage.length; i++) {
          if (ayahsInPage[i].surahName != null) {
            surahNames[ayahsInPage[i].surahNumber] = ayahsInPage[i].surahName!;
          }
          String text = ayahsInPage[i].text;
          if (ayahsInPage[i].numberInSurah == 1 &&
              ayahsInPage[i].surahNumber != 1 &&
              ayahsInPage[i].surahNumber != 9) {
            if (text.contains('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ')) {
              text = text
                  .replaceFirst('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ', '')
                  .trim();
            } else if (text.length > 38) {
              text = text.substring(38).trim();
            }
          }
          text = text.replaceAll(cleanRegex, '').trim();
          ayahsInPage[i] = ayahsInPage[i].copyWith(text: text);
        }
        fullQuranPages[pageNum] = ayahsInPage;
      }

      int startPage = 1;
      if (widget.pageNumber != null) {
        startPage = widget.pageNumber!;
      } else if (widget.surahNumber != null) {
        for (var entry in fullQuranPages.entries) {
          for (var ayah in entry.value) {
            if (ayah.surahNumber == widget.surahNumber) {
              startPage = entry.key;
              break;
            }
          }
          if (startPage != 1) break;
        }
      }

      final initialAyahs = fullQuranPages[startPage];
      if (initialAyahs != null && initialAyahs.isNotEmpty) {
        previousJuz = initialAyahs.first.juzNumber;
      }

      if (mounted) {
        setState(() {
          pagesAyahs = fullQuranPages;
          currentPage = startPage;
          isLoading = false;
          // حفظ عدد آيات السورة للمشغّل الصوتي
          if (widget.surahNumber != null) {
            int count = 0;
            for (final page in fullQuranPages.values) {
              for (final a in page) {
                if (a.surahNumber == widget.surahNumber) {
                  if (a.numberInSurah > count) count = a.numberInSurah;
                }
              }
            }
            _surahAyahCount = count;
          }
        });
        _animationController.forward();
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients) {
          _pageController.jumpToPage(startPage - 1);
        }
      });
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  String _getCurrentSurahName() {
    final ayahs = pagesAyahs[currentPage];
    if (ayahs != null && ayahs.isNotEmpty) {
      return 'سورة ${surahNames[ayahs.first.surahNumber] ?? ''}';
    }
    return '';
  }

  int _getCurrentJuz() {
    final ayahs = pagesAyahs[currentPage];
    if (ayahs != null && ayahs.isNotEmpty) return ayahs.first.juzNumber;
    return 1;
  }

  void _onPageChanged(int page) {
    if (!mounted) return;
    final actualPage = page + 1;
    final newJuz = _getJuzForPage(actualPage);
    if (previousJuz != null && newJuz != previousJuz) {
      _showJuzTransitionDialog(newJuz);
    }
    previousJuz = newJuz;
    setState(() => currentPage = actualPage);
    _animationController
      ..reset()
      ..forward();
  }

  int _getJuzForPage(int pageNum) {
    final ayahs = pagesAyahs[pageNum];
    if (ayahs != null && ayahs.isNotEmpty) return ayahs.first.juzNumber;
    return 1;
  }

  void _showJuzTransitionDialog(int newJuz) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_kPrimary, _kPrimaryLight],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: _kPrimary.withOpacity(0.5),
                  blurRadius: 20, spreadRadius: 2),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle),
              child: const Icon(Icons.auto_stories_rounded,
                  color: _kAccent, size: 40),
            ),
            const SizedBox(height: 20),
            const Text('الجزء الجديد',
                style: TextStyle(fontFamily: 'Amiri', fontSize: 28,
                    fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // وضع الليل يأخذ الأولوية على الـ Dark Mode العادي
    final effectiveDark = isDark || _nightMode;
    final pageBg     = _nightMode
        ? const Color(0xFF0A0A0A)
        : (isDark ? const Color(0xFF1A1A1A) : const Color(0xFFFFFDF5));
    final textColor  = _nightMode
        ? const Color(0xFFD4AF37)
        : (isDark ? const Color(0xFFEEEEEE) : const Color(0xFF1A1A2E));
    final borderClr  = _nightMode
        ? _kAccent.withOpacity(0.15)
        : (isDark ? _kAccent.withOpacity(0.2) : _kAccent.withOpacity(0.25));
    final bannerBg   = _nightMode
        ? const Color(0xFF1A1200)
        : (isDark ? const Color(0xFF2A2000) : const Color(0xFFF5E6C8));
    final indicatorBg = _nightMode
        ? const Color(0xFF1A1A1A)
        : (isDark ? const Color(0xFF2A2A2A) : Colors.white);

    return Scaffold(
      backgroundColor: pageBg,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _nightMode
                ? [const Color(0xFF0A0A0A), const Color(0xFF080808)]
                : isDark
                    ? [const Color(0xFF1A1A1A), const Color(0xFF121212)]
                    : [_kAccent.withOpacity(0.03), const Color(0xFFFFFDF5)],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            _buildAppBar(isDark),
            Expanded(child: isLoading
                ? const Center(child: CircularProgressIndicator(color: _kAccent))
                : _buildPageView(pageBg, textColor, borderClr, bannerBg, effectiveDark)),
            _buildPageIndicator(indicatorBg, effectiveDark),
          ]),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildAppBar(bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [_kPrimary, _kPrimaryLight],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: _kPrimary.withOpacity(0.3),
              blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _HeaderPatternPainter())),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_getCurrentSurahName(),
                    style: const TextStyle(fontFamily: 'Amiri', fontSize: 20,
                        fontWeight: FontWeight.bold, color: Colors.white),
                    textAlign: TextAlign.center),
                Text('الجزء ${_getCurrentJuz()}',
                    style: const TextStyle(fontFamily: 'Amiri',
                        fontSize: 11, color: _kAccent)),
              ]),
            ),
            // زر وضع الليل
            IconButton(
              icon: Icon(
                _nightMode ? Icons.light_mode_rounded : Icons.nightlight_rounded,
                color: _nightMode ? _kAccent : Colors.white70,
                size: 22,
              ),
              onPressed: () => setState(() => _nightMode = !_nightMode),
              tooltip: _nightMode ? 'وضع النهار' : 'وضع الليل',
            ),
            // ===== زر المشغّل الصوتي =====
            if (_surahAyahCount > 0)
              _buildAudioButton(),
            // زر المشاركة
            IconButton(
              icon: const Icon(Icons.share_rounded, color: Colors.white70, size: 22),
              onPressed: () => _shareCurrentPage(isDark),
              tooltip: 'مشاركة الصفحة',
            ),
            // البوكمارك
            IconButton(
              icon: Icon(
                bookmarkedPage == currentPage
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: bookmarkedPage == currentPage ? _kAccent : Colors.white,
                size: 26,
              ),
              onPressed: _toggleBookmark,
            ),
            // رقم الصفحة
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10)),
              child: Text('$currentPage',
                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 15,
                      fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ]),
        ),
      ]),
    );
  }

  // ===== زر المشغّل — يعرض نقطة خضراء عند التشغيل =====
  Widget _buildAudioButton() {
    final audio = context.watch<QuranAudioService>();
    final isActive = audio.isPlaying &&
        audio.currentSurah == (widget.surahNumber ?? 0);

    return GestureDetector(
      onTap: _showAudioSheet,
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              isActive
                  ? Icons.pause_circle_filled_rounded
                  : Icons.play_circle_filled_rounded,
              color: isActive ? _kAccent : Colors.white70,
              size: 26,
            ),
            // نقطة خضراء تشير للتشغيل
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
          ],
        ),
      ),
    );
  }

  // ===== Bottom Sheet المشغّل =====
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

  // ===== مشاركة الصفحة الحالية =====
  Future<void> _shareCurrentPage(bool isDark) async {
    final ayahs = pagesAyahs[currentPage];
    if (ayahs == null || ayahs.isEmpty) return;

    // أول آية في الصفحة
    final firstAyah = ayahs.first;
    final surahName = surahNames[firstAyah.surahNumber] ?? '';

    // نبني بطاقة مؤقتة ونلتقطها
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: _shareKey,
              child: AyahShareCard(
                ayahText: firstAyah.text,
                surahName: surahName,
                ayahNumber: firstAyah.numberInSurah,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    await ShareService.shareWidget(
                      repaintKey: _shareKey,
                      text: '${firstAyah.text}\n\nسورة $surahName • آية ${firstAyah.numberInSurah}\n\nمن تطبيق دليلك',
                    );
                  },
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('مشاركة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إلغاء',
                      style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageView(Color pageBg, Color textColor, Color borderClr,
      Color bannerBg, bool isDark) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: PageView.builder(
        controller: _pageController,
        reverse: true,
        itemCount: 604,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, index) {
          final pageNum = index + 1;
          final ayahs = pagesAyahs[pageNum];
          return ayahs != null
              ? _buildQuranPage(pageNum, ayahs, pageBg, textColor,
                  borderClr, bannerBg, isDark)
              : const Center(
                  child: CircularProgressIndicator(color: _kAccent));
        },
      ),
    );
  }

  Widget _buildQuranPage(int pageNumber, List<Ayah> ayahs, Color pageBg,
      Color textColor, Color borderClr, Color bannerBg, bool isDark) {
    final isCenteredPage = pageNumber == 1 || pageNumber == 2;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: pageBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderClr, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(children: [
          Column(children: [
            Container(height: 3, color: _kAccent),
            Expanded(
              child: Container(
                alignment: isCenteredPage
                    ? Alignment.center
                    : Alignment.topCenter,
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text.rich(
                        TextSpan(children: _buildInlineContent(
                            ayahs, isCenteredPage, textColor, bannerBg, isDark)),
                        textAlign: TextAlign.justify,
                        style: TextStyle(
                          fontFamily: 'UthmanicHafs',
                          fontSize: 20,
                          height: 1.7,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('$pageNumber',
                  style: const TextStyle(fontFamily: 'Amiri',
                      color: _kPrimary, fontWeight: FontWeight.bold)),
            ),
          ]),
          // شريط الـ bookmark
          if (bookmarkedPage == pageNumber)
            Positioned(
              top: 0, right: 20,
              child: CustomPaint(
                  painter: _BookmarkRibbonPainter(color: _kAccent),
                  size: const Size(24, 40)),
            ),
        ]),
      ),
    );
  }

  List<InlineSpan> _buildInlineContent(List<Ayah> ayahs, bool isCenteredPage,
      Color textColor, Color bannerBg, bool isDark) {
    final List<InlineSpan> spans = [];
    int? lastSurahId;

    for (var ayah in ayahs) {
      if (lastSurahId != ayah.surahNumber) {
        lastSurahId = ayah.surahNumber;
        if (ayah.numberInSurah == 1) {
          spans.add(WidgetSpan(
              child: _buildSurahBanner(
                  surahNames[ayah.surahNumber] ?? '', bannerBg, isDark)));
          if (ayah.surahNumber != 1 && ayah.surahNumber != 9) {
            spans.add(WidgetSpan(
              child: Container(
                width: double.infinity,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
                  style: TextStyle(
                      fontFamily: 'UthmanicHafs',
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                      color: textColor),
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
          style: const TextStyle(color: _kAccent)));
    }
    return spans;
  }

  Widget _buildSurahBanner(String name, Color bannerBg, bool isDark) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: bannerBg, borderRadius: BorderRadius.circular(8)),
      child: Text('سورة $name',
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Amiri', fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? _kAccent : _kPrimary)),
    );
  }

  Widget _buildPageIndicator(Color bg, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.08),
              blurRadius: 10),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          icon: Icon(Icons.chevron_right_rounded,
              color: isDark ? Colors.grey[300] : Colors.black87),
          onPressed: currentPage < 604
              ? () => _pageController.nextPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut)
              : null,
        ),
        Text('$currentPage / 604',
            style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87)),
        IconButton(
          icon: Icon(Icons.chevron_left_rounded,
              color: isDark ? Colors.grey[300] : Colors.black87),
          onPressed: currentPage > 1
              ? () => _pageController.previousPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut)
              : null,
        ),
      ]),
    );
  }
}

// --- Painters ---
class _BookmarkRibbonPainter extends CustomPainter {
  final Color color;
  _BookmarkRibbonPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..lineTo(0, size.height)
      ..lineTo(size.width / 2, size.height * 0.7)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeaderPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = -size.height; i < size.width + size.height; i += 20) {
      canvas.drawLine(
          Offset(i, 0), Offset(i + size.height, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

extension AyahExtension on Ayah {
  Ayah copyWith({String? text}) => Ayah(
        number: number,
        text: text ?? this.text,
        numberInSurah: numberInSurah,
        surahNumber: surahNumber,
        juzNumber: juzNumber,
        hizbNumber: hizbNumber,
        pageNumber: pageNumber,
        surahName: surahName,
      );
}

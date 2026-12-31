import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../theme/app_colors.dart';
import '../utils/arabic_text.dart';


class QuranSearchScreen extends StatefulWidget {
  const QuranSearchScreen({super.key});
  @override
  State<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends State<QuranSearchScreen> {
  final _ctrl   = TextEditingController();
  final _focus  = FocusNode();

  List<_AyahResult> _results      = [];
  bool              _isLoading    = false;
  bool              _hasSearched  = false;
  Map<int, List<Ayah>> _allPages  = {};
  bool              _pagesLoaded  = false;
  final _folded = <Ayah, FoldedText>{};

  Future<void> _loadPages() async {
    if (_pagesLoaded) return;
    setState(() => _isLoading = true);
    try {
      _allPages    = await QuranApi.getAllPagesAyahs();
      _pagesLoaded = true;
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _search(String query) async {
    final q = arabicQuery(query);
    if (q == null || query.trim().length < 2) {
      setState(() => _isLoading = false);
      return;
    }
    await _loadPages();
    final results = <_AyahResult>[];
    for (final entry in _allPages.entries) {
      for (final ayah in entry.value) {
        final folded = _folded[ayah] ??= FoldedText(ayah.text);
        if (folded.contains(q)) {
          results.add(_AyahResult(
              ayah: ayah, page: entry.key,
              match: folded.firstMatch(q)));
        }
      }
    }
    if (mounted) {
      setState(() {
        _results     = results;
        _hasSearched = true;
        _isLoading   = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadPages();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
        body: Column(children: [
          // ── Search bar header ──
          _buildSearchHeader(isDark),

          // ── Body ──
          Expanded(child: _buildBody(isDark)),
        ]),
      ),
    );
  }

  Widget _buildSearchHeader(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kPrimary, kPrimaryMid],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: kPrimary.withValues(alpha: 0.3),
              blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Row(children: [
            // back
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 17),
              ),
            ),

            const SizedBox(width: 10),

            // search field
            Expanded(
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: kAccent.withValues(alpha: 0.3), width: 1),
                ),
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  textDirection: TextDirection.rtl,
                  textAlignVertical: TextAlignVertical.center,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'ابحث في آيات القرآن...',
                    hintStyle: const TextStyle(
                        color: Colors.white54, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    suffixIcon: _ctrl.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _ctrl.clear();
                              setState(() {
                                _results     = [];
                                _hasSearched = false;
                              });
                            },
                            child: const Icon(Icons.clear_rounded,
                                color: Colors.white54, size: 18),
                          )
                        : null,
                  ),
                  onChanged: (v) => setState(() {}),
                  onSubmitted: (v) {
                    setState(() => _isLoading = true);
                    _search(v);
                  },
                ),
              ),
            ),

            const SizedBox(width: 10),

            // search button
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                FocusScope.of(context).unfocus();
                setState(() => _isLoading = true);
                _search(_ctrl.text);
              },
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [kAccent, kAccentLight]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(
                      color: kAccent.withValues(alpha: 0.35), blurRadius: 8)],
                ),
                child: const Center(
                  child: Text('بحث',
                      style: TextStyle(color: Colors.white,
                          fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildBody(bool isDark) {
    if (_isLoading) {
      return Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: kPrimary.withValues(alpha: 0.1),
            border: Border.all(color: kAccent.withValues(alpha: 0.3), width: 1.5),
          ),
          child: const Center(child: CircularProgressIndicator(
              color: kAccent, strokeWidth: 2.5)),
        ),
        const SizedBox(height: 16),
        Text(!_pagesLoaded ? 'جاري تحميل القرآن...' : 'جاري البحث...',
            style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey[600])),
      ]));
    }

    if (!_hasSearched) {
      return Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: kPrimary.withValues(alpha: isDark ? 0.15 : 0.06),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.search_rounded,
              size: 48, color: kAccent),
        ),
        const SizedBox(height: 20),
        const Text('ابحث عن أي آية',
            style: TextStyle(fontFamily: 'Amiri', fontSize: 20,
                color: Colors.grey)),
        const SizedBox(height: 8),
        Text('اكتب كلمة أو جزءاً من آية كريمة',
            style: TextStyle(fontSize: 13,
                color: isDark ? Colors.grey[600] : Colors.grey[500])),
      ]));
    }

    if (_results.isEmpty) {
      return Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.search_off_rounded, size: 60, color: Colors.grey),
        const SizedBox(height: 16),
        Text('لا توجد نتائج لـ "${_ctrl.text}"',
            style: TextStyle(fontSize: 15,
                color: isDark ? Colors.grey[400] : Colors.grey[600])),
      ]));
    }

    return Column(children: [
      // results count bar
      Container(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
                color: kPrimary, borderRadius: BorderRadius.circular(20)),
            child: Text('${_results.length} نتيجة',
                style: const TextStyle(color: Colors.white,
                    fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('لـ "${_ctrl.text}"',
                style: TextStyle(fontSize: 13,
                    color: isDark ? Colors.grey[400] : Colors.grey[600]),
                overflow: TextOverflow.ellipsis),
          ),
        ]),
      ),

      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
          physics: const BouncingScrollPhysics(),
          itemCount: _results.length,
          itemBuilder: (_, i) =>
              _ResultCard(result: _results[i], isDark: isDark),
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────
//  Result card
// ─────────────────────────────────────────────
class _ResultCard extends StatelessWidget {
  final _AyahResult result;
  final bool isDark;
  const _ResultCard({required this.result, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.pushNamed(context, '/quran/page/${result.page}');
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.055),
            blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
          // header strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: kPrimary.withValues(alpha: isDark ? 0.25 : 0.06),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'سورة ${Ayah.getSurahName(result.ayah.surahNumber)}'
                  ' • آية ${result.ayah.numberInSurah}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                      color: isDark ? Colors.grey[300] : kPrimary),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: kAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('ص ${result.page}',
                      style: const TextStyle(fontSize: 11,
                          color: kAccent, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          // ayah text
          Padding(
            padding: const EdgeInsets.all(14),
            child: _HighlightedText(
                text: result.ayah.text,
                match: result.match,
                isDark: isDark),
          ),
        ]),
      ),
    );
  }
}

class _HighlightedText extends StatelessWidget {
  final String text;
  final (int, int)? match;
  final bool isDark;
  const _HighlightedText(
      {required this.text, required this.match, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final m = match;
    if (m == null) {
      return Text(text,
          textDirection: TextDirection.rtl,
          style: TextStyle(fontFamily: 'Amiri', fontSize: 18,
              height: 1.8,
              color: isDark ? Colors.white : const Color(0xFF1A1A2E)));
    }

    final (origIdx, origEnd) = m;

    return RichText(
      textDirection: TextDirection.rtl,
      text: TextSpan(
        style: TextStyle(fontFamily: 'Amiri', fontSize: 18, height: 1.8,
            color: isDark ? Colors.white : const Color(0xFF1A1A2E)),
        children: [
          if (origIdx > 0) TextSpan(text: text.substring(0, origIdx)),
          TextSpan(
            text: text.substring(origIdx, origEnd),
            style: TextStyle(
              backgroundColor: isDark
                  ? kAccent.withValues(alpha: 0.25)
                  : const Color(0xFFFFF3CD),
              color: isDark ? kAccentLight : const Color(0xFF8B4513),
              fontWeight: FontWeight.bold,
            ),
          ),
          if (origEnd < text.length)
            TextSpan(text: text.substring(origEnd)),
        ],
      ),
    );
  }
}

class _AyahResult {
  final Ayah   ayah;
  final int    page;
  final (int, int)? match;
  const _AyahResult(
      {required this.ayah, required this.page, required this.match});
}

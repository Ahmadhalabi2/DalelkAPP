import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/quran_api.dart';

const _kPrimary = Color(0xFF1b4332);
const _kAccent  = Color(0xFFC5A059);

class QuranSearchScreen extends StatefulWidget {
  const QuranSearchScreen({super.key});
  @override
  State<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends State<QuranSearchScreen> {
  final _ctrl    = TextEditingController();
  final _focus   = FocusNode();
  List<_AyahResult> _results = [];
  bool _isLoading  = false;
  bool _hasSearched = false;
  Map<int, List<Ayah>> _allPages = {};
  bool _pagesLoaded = false;

  String _normalizeArabic(String t) {
    t = t.replaceAll(RegExp(r'[\u064B-\u0652]'), '');   // تشكيل
    t = t.replaceAll(RegExp(r'[أإآ]'), 'ا');
    t = t.replaceAll('ة', 'ه');
    t = t.replaceAll('ى', 'ي');
    return t.trim();
  }

  Future<void> _loadPages() async {
    if (_pagesLoaded) return;
    setState(() => _isLoading = true);
    try {
      _allPages    = await QuranApi.getAllPagesAyahs();
      _pagesLoaded = true;
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _search(String query) async {
    if (query.trim().length < 2) return;
    await _loadPages();

    final q = _normalizeArabic(query.trim());
    final results = <_AyahResult>[];

    for (final entry in _allPages.entries) {
      for (final ayah in entry.value) {
        final text = _normalizeArabic(ayah.text);
        if (text.contains(q)) {
          results.add(_AyahResult(
            ayah: ayah,
            page: entry.key,
            query: query.trim(),
          ));
        }
      }
    }

    setState(() {
      _results    = results;
      _hasSearched = true;
      _isLoading  = false;
    });
  }

  @override
  void initState() {
    super.initState();
    // تحميل الصفحات في الخلفية
    _loadPages();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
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
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: TextField(
          controller: _ctrl,
          focusNode: _focus,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: InputDecoration(
            hintText: 'ابحث في آيات القرآن الكريم...',
            hintStyle: const TextStyle(color: Colors.white60),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            suffixIcon: _ctrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.white70),
                    onPressed: () {
                      _ctrl.clear();
                      setState(() { _results = []; _hasSearched = false; });
                    })
                : null,
          ),
          onChanged: (v) => setState(() {}),
          onSubmitted: (v) {
            setState(() => _isLoading = true);
            _search(v);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _isLoading = true);
              _search(_ctrl.text);
            },
            child: const Text('بحث',
                style: TextStyle(color: _kAccent,
                    fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
      body: _buildBody(isDark),
    );
  }

  Widget _buildBody(bool isDark) {
    if (_isLoading) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const CircularProgressIndicator(color: _kPrimary),
          const SizedBox(height: 16),
          Text(!_pagesLoaded ? 'جاري تحميل القرآن...' : 'جاري البحث...',
              style: TextStyle(
                  color: isDark ? Colors.grey[300] : Colors.grey[700])),
        ]),
      );
    }

    if (!_hasSearched) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.search, size: 80,
              color: isDark ? Colors.grey[700] : Colors.grey[300]),
          const SizedBox(height: 16),
          Text('اكتب كلمة أو جزءاً من آية للبحث',
              style: TextStyle(
                  fontSize: 16,
                  color: isDark ? Colors.grey[400] : Colors.grey[500])),
          const SizedBox(height: 8),
          Text('مثال: الرحمن الرحيم',
              style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.grey[600] : Colors.grey[400])),
        ]),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.search_off, size: 80,
              color: isDark ? Colors.grey[700] : Colors.grey[300]),
          const SizedBox(height: 16),
          Text('لا توجد نتائج لـ "${_ctrl.text}"',
              style: TextStyle(
                  fontSize: 16,
                  color: isDark ? Colors.grey[400] : Colors.grey[600])),
        ]),
      );
    }

    return Column(
      children: [
        // عدد النتائج
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: _kPrimary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('${_results.length} نتيجة',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 10),
            Text('للبحث عن "${_ctrl.text}"',
                style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.grey[400] : Colors.grey[600])),
          ]),
        ),
        // النتائج
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _results.length,
            itemBuilder: (_, i) => _buildResultCard(_results[i], isDark),
          ),
        ),
      ],
    );
  }

  Widget _buildResultCard(_AyahResult r, bool isDark) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
          context, '/quran/page/${r.page}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                blurRadius: 10),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _kPrimary.withOpacity(isDark ? 0.3 : 0.07),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'سورة ${Ayah.getSurahName(r.ayah.surahNumber)} • آية ${r.ayah.numberInSurah}',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold,
                      color: isDark ? Colors.grey[300] : _kPrimary),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _kAccent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('صفحة ${r.page}',
                      style: const TextStyle(
                          fontSize: 11, color: _kAccent,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          // نص الآية مع تمييز الكلمة المبحوث عنها
          Padding(
            padding: const EdgeInsets.all(14),
            child: _buildHighlightedText(r.ayah.text, r.query, isDark),
          ),
        ]),
      ),
    );
  }

  /// تمييز الكلمة المبحوث عنها بلون مختلف
  Widget _buildHighlightedText(String text, String query, bool isDark) {
    final normalized   = _normalizeArabic(text);
    final normQuery    = _normalizeArabic(query);
    final lowerIdx     = normalized.indexOf(normQuery);

    if (lowerIdx == -1) {
      return Text(text,
          textDirection: TextDirection.rtl,
          style: TextStyle(
              fontFamily: 'Amiri', fontSize: 18, height: 1.8,
              color: isDark ? Colors.white : const Color(0xFF1A1A2E)));
    }

    // نبحث عن الموضع في النص الأصلي (تقريبي لأن التطبيع يزيل أحرفاً)
    final spans = <TextSpan>[];
    int start = 0;
    int searchFrom = 0;

    while (true) {
      final normSub  = _normalizeArabic(text.substring(searchFrom));
      final foundIdx = normSub.indexOf(normQuery);
      if (foundIdx == -1) break;

      // نحاول نقدّر الموضع في النص الأصلي
      int origIdx = searchFrom + foundIdx;
      // تعديل للفرق بين النص المطبّع والأصلي
      while (origIdx < text.length &&
          _normalizeArabic(text.substring(searchFrom, origIdx))
              .length < foundIdx) {
        origIdx++;
      }
      int origEnd = origIdx + normQuery.length;
      while (origEnd < text.length &&
          _normalizeArabic(text.substring(origIdx, origEnd))
              .length < normQuery.length) {
        origEnd++;
      }
      origEnd = origEnd.clamp(origIdx, text.length);

      if (origIdx > start) {
        spans.add(TextSpan(text: text.substring(start, origIdx)));
      }
      spans.add(TextSpan(
        text: text.substring(origIdx, origEnd),
        style: const TextStyle(
          backgroundColor: Color(0xFFFFF3CD),
          color: Color(0xFF8B4513),
          fontWeight: FontWeight.bold,
        ),
      ));
      start       = origEnd;
      searchFrom  = origEnd;
      if (searchFrom >= text.length) break;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start)));
    }

    return RichText(
      textDirection: TextDirection.rtl,
      text: TextSpan(
        style: TextStyle(
            fontFamily: 'Amiri', fontSize: 18, height: 1.8,
            color: isDark ? Colors.white : const Color(0xFF1A1A2E)),
        children: spans,
      ),
    );
  }
}

class _AyahResult {
  final Ayah   ayah;
  final int    page;
  final String query;
  const _AyahResult({required this.ayah, required this.page, required this.query});
}

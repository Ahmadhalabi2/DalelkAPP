import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../utils/arabic_text.dart';
import '../widgets/kit.dart';
import 'quran_screen.dart';

class QuranSearchScreen extends StatefulWidget {
  const QuranSearchScreen({super.key});
  @override
  State<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends State<QuranSearchScreen> {
  static const _limit = 200;
  List<(Ayah, FoldedText)>? _index;
  List<Surah> _allSurahs = const [];
  Timer? _debounce;
  String _query = '';
  List<Surah> _surahs = const [];
  List<(Ayah, (int, int)?)> _ayahs = const [];
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _buildIndex();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _buildIndex() async {
    final q = await QuranApi.load();
    final index = <(Ayah, FoldedText)>[];
    // على دفعات صغيرة كي لا تتجمد لوحة المفاتيح أثناء الفهرسة
    for (final (i, page) in q.pages.indexed) {
      if (!mounted) return;
      for (final a in page) {
        index.add((a, FoldedText(a.text)));
      }
      if (i % 12 == 11) await Future<void>.delayed(Duration.zero);
    }
    if (!mounted) return;
    setState(() {
      _allSurahs = q.surahs;
      _index = index;
    });
    _search();
  }

  void _onChanged(String v) {
    _query = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _search);
  }

  void _search() {
    final q = _query.trim().length < 2 ? null : arabicQuery(_query);
    final index = _index;
    if (index == null) return;
    setState(() {
      _surahs = const [];
      _ayahs = const [];
      _total = 0;
      if (q == null) return;
      _surahs = [
        for (final s in _allSurahs) if (FoldedText(s.name).contains(q)) s,
      ];
      final hits = <(Ayah, (int, int)?)>[];
      for (final (a, f) in index) {
        if (!f.contains(q)) continue;
        _total++;
        if (hits.length < _limit) hits.add((a, f.firstMatch(q)));
      }
      _ayahs = hits;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: TextField(
            autofocus: true,
            onChanged: _onChanged,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
                hintText: 'كلمة من آية أو اسم سورة', isDense: true),
          ),
        ),
      ),
      body: _query.trim().length < 2
          ? const MessageView(
              icon: Icons.search_rounded,
              text: 'اكتب كلمتين من الآية بالإملاء العادي،\nبلا تشكيل.')
          : _index == null
              ? const Center(child: CircularProgressIndicator())
              : _surahs.isEmpty && _ayahs.isEmpty
                  ? const MessageView(
                      icon: Icons.search_off_rounded,
                      text: 'لا توجد نتيجة. جرّب كلمة أقصر من الآية.')
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 32),
                      itemCount: _surahs.length + 1 + _ayahs.length,
                      itemBuilder: (_, i) {
                        if (i < _surahs.length) {
                          return SizedBox(height: 70, child: SurahTile(_surahs[i]));
                        }
                        if (i == _surahs.length) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                            child: QuranDigits(
                                _total > _limit
                                    ? '${ayat(_total)}، يظهر أول ${ar(_limit)}'
                                    : _total == 0 ? '' : ayat(_total),
                                style: TextStyle(color: p.muted)),
                          );
                        }
                        final (a, m) = _ayahs[i - _surahs.length - 1];
                        return _Hit(a, m);
                      },
                    ),
    );
  }
}

class _Hit extends StatelessWidget {
  final Ayah ayah;
  final (int, int)? match;
  const _Hit(this.ayah, this.match);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = ayah.text;
    final (s, e) = match ?? (0, 0);
    return InkWell(
      onTap: () =>
          Navigator.pushNamed(context, '/quran/page/${ayah.pageNumber}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(text: attachWaqfMarks(t.substring(0, s))),
              TextSpan(
                  text: attachWaqfMarks(t.substring(s, e)),
                  style: TextStyle(color: p.primary, backgroundColor: p.tint)),
              TextSpan(text: attachWaqfMarks(t.substring(e))),
            ]),
            style: TextStyle(
                fontFamily: kQuranFont, fontSize: 20, height: 2, color: p.ink),
          ),
          QuranDigits(
              '${ayah.surahName}، الآية ${ar(ayah.numberInSurah)}، صفحة ${ar(ayah.pageNumber)}',
              style: TextStyle(fontSize: 13, color: p.muted)),
        ]),
      ),
    );
  }
}

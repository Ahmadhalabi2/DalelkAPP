import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/quran_api.dart';
import '../services/reading_progress.dart';
import '../widgets/kit.dart';

class QuranScreen extends StatelessWidget {
  const QuranScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('القرآن الكريم'),
          actions: [
            IconButton(
                tooltip: 'بحث في القرآن',
                onPressed: () => Navigator.pushNamed(context, '/quran-search'),
                icon: const Icon(Icons.search_rounded)),
            const SizedBox(width: 6),
          ],
          bottom: TabBar(
            labelStyle: const TextStyle(
                fontFamily: kTextFont, fontSize: 15, fontWeight: FontWeight.w600),
            dividerColor: p.line,
            tabs: const [Tab(text: 'السور'), Tab(text: 'الأجزاء')],
          ),
        ),
        body: FutureBuilder<Quran>(
          future: QuranApi.load(),
          builder: (context, snap) {
            if (snap.hasError) {
              return const MessageView(
                  icon: Icons.error_outline_rounded, text: 'تعذّر فتح المصحف.');
            }
            if (!snap.hasData) return const SizedBox.shrink();
            return Column(children: [
              const _Resume(),
              Expanded(
                child: TabBarView(children: [
                  ListView.builder(
                    itemExtent: 70,
                    itemCount: 114,
                    itemBuilder: (_, i) => SurahTile(snap.data!.surahs[i]),
                  ),
                  ListView.builder(
                    itemExtent: 70,
                    itemCount: 30,
                    itemBuilder: (_, i) => _JuzTile(i + 1, snap.data!),
                  ),
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _Resume extends StatelessWidget {
  const _Resume();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge(
            [ReadingProgress.lastPage, ReadingProgress.bookmark]),
        builder: (context, _) {
          final last = ReadingProgress.lastPage.value;
          final mark = ReadingProgress.bookmark.value;
          if (last == null && mark == null) return const SizedBox.shrink();
          Widget button(IconData icon, String label, int page) => Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, '/quran/page/$page'),
                  icon: Icon(icon, size: 20),
                  label: QuranDigits('$label ${ar(page)}'),
                ),
              );
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(children: [
              if (last != null)
                button(Icons.auto_stories_outlined, 'تابع: صفحة', last),
              if (last != null && mark != null) const SizedBox(width: 10),
              if (mark != null)
                button(Icons.bookmark_outline_rounded, 'العلامة:', mark),
            ]),
          );
        },
      );
}

class SurahTile extends StatelessWidget {
  final Surah surah;
  const SurahTile(this.surah, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: () => Navigator.pushNamed(context, '/quran/${surah.number}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          StarNumber(surah.number),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(surah.name,
                      style: TextStyle(
                          fontFamily: kDisplayFont, wordSpacing: 4,
                          fontSize: 20, height: 1.3, color: p.ink)),
                  QuranDigits(
                      '${surah.isMeccan ? 'مكية' : 'مدنية'}، ${ayat(surah.ayahCount)}',
                      style: TextStyle(fontSize: 13, color: p.muted)),
                ]),
          ),
          QuranDigits(ar(surah.startPage),
              style: TextStyle(fontSize: 15, color: p.muted)),
        ]),
      ),
    );
  }
}

class _JuzTile extends StatelessWidget {
  final int juz;
  final Quran quran;
  const _JuzTile(this.juz, this.quran);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final page = QuranApi.getJuzStartPage(juz);
    final start = quran.page(page).firstWhere((a) => a.juzNumber == juz);
    return InkWell(
      onTap: () => Navigator.pushNamed(context, '/quran/page/$page'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          StarNumber(juz),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QuranDigits('الجزء ${ar(juz)}',
                      style: TextStyle(
                          fontFamily: kDisplayFont, wordSpacing: 4,
                          fontSize: 20, height: 1.3, color: p.ink)),
                  QuranDigits('يبدأ من ${start.surahName}، الآية ${ar(start.numberInSurah)}',
                      style: TextStyle(fontSize: 13, color: p.muted)),
                ]),
          ),
          QuranDigits(ar(page), style: TextStyle(fontSize: 15, color: p.muted)),
        ]),
      ),
    );
  }
}

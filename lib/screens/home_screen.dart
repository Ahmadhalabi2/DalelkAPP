import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/daily_verses.dart';
import '../models/models.dart';
import '../services/hijri_service.dart';
import '../services/prayer_state.dart';
import '../services/quran_api.dart';
import '../services/reading_progress.dart';
import '../services/share_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/khatma_plan_view.dart';
import '../widgets/kit.dart';
import '../widgets/sky_header.dart';
import 'city_picker.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
        value: overlayFor(Brightness.dark),
        child: Scaffold(
          body: ListView(padding: EdgeInsets.zero, children: [
            SkyHeader(
              onPickLocation: () => pickCity(context),
              onTap: () => AppShell.select('/prayer-times'),
              top: const _TopRow(),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SeasonCard(),
                  KhatmaTodayCard(),
                  _ContinueReading(),
                  SizedBox(height: 12),
                  _QuickRow(),
                  SizedBox(height: 12),
                  _DailyVerse(),
                ],
              ),
            ),
          ]),
        ),
      );
}

class _TopRow extends StatelessWidget {
  const _TopRow();

  @override
  Widget build(BuildContext context) {
    final now = context.select<PrayerState, DateTime>((s) => s.now);
    final city = context.select<PrayerState, String>((s) => s.location?.city ?? '');
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 18, 0),
      child: Row(children: [
        const LogoMark(size: 38),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${kWeekdays[now.weekday - 1]} ${HijriService.of(now)}',
                style: const TextStyle(
                    fontSize: 14.5, fontWeight: FontWeight.w600)),
            Text(city.isEmpty ? formatDate(now) : '${formatDate(now)}، $city',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5)),
          ]),
        ),
        IconButton(
            tooltip: 'بحث في القرآن',
            onPressed: () => Navigator.pushNamed(context, '/quran-search'),
            icon: const Icon(Icons.search_rounded, color: Colors.white)),
      ]),
    );
  }
}

/// بطاقة رمضان أو العيد، وتختفي خارج الموسم.
class _SeasonCard extends StatelessWidget {
  const _SeasonCard();

  @override
  Widget build(BuildContext context) {
    final now = context.select<PrayerState, DateTime>((s) => s.now);
    final season = Season.at(now);
    final (title, body, route) = switch (season.kind) {
      SeasonKind.none => ('', '', ''),
      SeasonKind.beforeRamadan => (
          season.day == 1 ? 'رمضان غداً' : 'رمضان بعد ${inDays(season.day)}',
          'الإمساكية وخطة الختمة جاهزة لتبدأ مستعدّاً',
          '/ramadan'
        ),
      SeasonKind.ramadan => (
          'اليوم ${ar(season.day)} من رمضان',
          'الإمساكية، وصيامك وختمتك يوماً بيوم',
          '/ramadan'
        ),
      SeasonKind.eidFitr => (
          'عيد فطر مبارك',
          'التكبيرات وسنن العيد وبطاقات التهنئة',
          '/eid'
        ),
      SeasonKind.eidAdha => (
          'عيد أضحى مبارك',
          'التكبيرات وبطاقات التهنئة',
          '/eid'
        ),
    };
    if (route.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(context, route),
        child: TilePanel(
          padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontFamily: kDisplayFont, wordSpacing: 4,
                            fontSize: 24,
                            color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(body,
                        style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.6,
                            color: Color(0xFFCFE0E0))),
                  ]),
            ),
            const Icon(Icons.nightlight_round, color: kSaffron, size: 34),
            const Icon(Icons.chevron_right, color: Colors.white, size: 20),
          ]),
        ),
      ),
    );
  }
}

class _ContinueReading extends StatelessWidget {
  const _ContinueReading();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: ReadingProgress.lastPage,
        builder: (context, page, _) {
          final p = context.palette;
          return AppCard(
            onTap: () => Navigator.pushNamed(context, '/quran/page/${page ?? 1}'),
            child: Row(children: [
              Icon(Icons.auto_stories_outlined, size: 30, color: p.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(page == null ? 'ابدأ القراءة' : 'تابع القراءة',
                          style: TextStyle(fontSize: 13, color: p.muted)),
                      FutureBuilder<Quran>(
                        future: QuranApi.load(),
                          builder: (_, snap) => Text(
                            snap.hasData
                                ? 'سورة ${snap.data!.page(page ?? 1).first.surahName}'
                                : 'المصحف',
                            style: TextStyle(
                                fontFamily: kDisplayFont, wordSpacing: 4,
                                fontSize: 21,
                                color: p.ink)),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                            value: (page ?? 0) / QuranApi.totalPages,
                            minHeight: 4,
                            color: p.primary,
                            backgroundColor: p.tint),
                      ),
                    ]),
              ),
              const SizedBox(width: 16),
              Text('صفحة\n${ar(page ?? 1)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.6, color: p.muted)),
            ]),
          );
        },
      );
}

class _QuickRow extends StatelessWidget {
  const _QuickRow();

  static const _items = [
    ('المسبحة', Icons.touch_app_outlined, '/masbaha'),
    ('القبلة', Icons.explore_outlined, '/qibla'),
    ('الأدعية', Icons.volunteer_activism_outlined, '/duaa'),
    ('الختمة', Icons.task_alt_rounded, '/quran-tracker'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(children: [
      for (final (i, (label, icon, route)) in _items.indexed) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(
          child: AppCard(
            padding: const EdgeInsets.symmetric(vertical: 14),
            onTap: () => Navigator.pushNamed(context, route),
            child: Column(children: [
              Icon(icon, color: p.primary, size: 26),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(fontSize: 13, color: p.ink)),
            ]),
          ),
        ),
      ],
    ]);
  }
}

class _DailyVerse extends StatelessWidget {
  const _DailyVerse();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = context.select<PrayerState, DateTime>((s) => s.now);
    final (surah, ayah) =
        kDailyVerses[daysBetween(DateTime(2026), now) % kDailyVerses.length];
    return FutureBuilder<Quran>(
      future: QuranApi.load(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox(height: 120);
        final verse = snap.data!.ayah(surah, ayah);
        return AppCard(
          color: p.tint,
          onTap: () =>
              Navigator.pushNamed(context, '/quran/page/${verse.pageNumber}'),
          child: Column(children: [
            QuranText(verse, size: 21),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: Text('${verse.surahName}، الآية ${ar(ayah)}',
                    style: TextStyle(fontSize: 13, color: p.muted)),
              ),
              IconButton(
                  tooltip: 'مشاركة الآية',
                  onPressed: () => shareAyah(context, verse),
                  icon: Icon(Icons.ios_share_rounded, size: 20, color: p.primary)),
            ]),
          ]),
        );
      },
    );
  }
}

/// نص آية بخط المصحف، كما يظهر خارج صفحة القراءة.
class QuranText extends StatelessWidget {
  final Ayah ayah;
  final double size;
  final Color? color;
  const QuranText(this.ayah, {super.key, this.size = 22, this.color});

  @override
  Widget build(BuildContext context) => Text(ayah.displayText,
      textAlign: TextAlign.center,
      style: TextStyle(
          fontFamily: kQuranFont,
          fontSize: size,
          height: 2.1,
          color: color ?? context.palette.ink));
}


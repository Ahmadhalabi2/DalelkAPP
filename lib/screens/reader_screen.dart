import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/khatma_plan.dart';
import '../services/quran_api.dart';
import '../services/quran_audio_service.dart';
import '../services/reader_settings.dart';
import '../services/reading_progress.dart';
import '../services/share_service.dart';
import '../widgets/khatma_plan_view.dart';
import '../widgets/kit.dart';
import '../widgets/mushaf_page.dart';
import '../widgets/quran_audio_player.dart';
import '../widgets/tafsir_sheet.dart';
import 'memorize_screen.dart';

/// قراءة المصحف: الصفحة وحدها على كامل الشاشة، ولمسة تُظهر الأدوات أو تخفيها.
class ReaderScreen extends StatefulWidget {
  final int? surah;
  final int? page;
  const ReaderScreen({super.key, this.surah, this.page});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  static const _screen = MethodChannel('dalelk/screen');
  final _audio = QuranAudioService();
  late final _khatma = KhatmaTracker(onFinished: () {
    if (mounted) showKhatmaDone(context);
  });
  PageController? _pages;
  Quran? _quran;
  bool _failed = false;
  int _page = 1;
  bool _tools = true;
  Timer? _intro;
  EdgeInsets? _safeArea;

  @override
  void initState() {
    super.initState();
    _keepScreenOn(true);
    _audio.addListener(_followAudio);
    _load();
  }

  Future<void> _load() async {
    try {
      final quran = await QuranApi.load();
      if (!mounted) return;
      final surah = widget.surah?.clamp(1, 114);
      _page = (widget.page ??
              (surah == null ? 1 : quran.surahs[surah - 1].startPage))
          .clamp(1, QuranApi.totalPages);
      setState(() {
        _quran = quran;
        _pages = PageController(initialPage: _page - 1);
      });
      ReadingProgress.saveLast(_page);
      _khatma.open(_page);
      // الأدوات تعرّف بنفسها لحظة ثم تترك الصفحة كاملة
      _intro = Timer(const Duration(milliseconds: 2500), () => _setTools(false));
    } catch (e) {
      debugPrint('Quran load failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _audio.removeListener(_followAudio);
    _intro?.cancel();
    _khatma.dispose();
    _pages?.dispose();
    _keepScreenOn(false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _keepScreenOn(bool on) async {
    try {
      await _screen.invokeMethod<void>('keepOn', on);
    } on MissingPluginException {
      // غير متاح خارج أندرويد
    }
  }

  void _setTools(bool visible) {
    _intro?.cancel();
    if (_tools == visible) return;
    setState(() => _tools = visible);
    SystemChrome.setEnabledSystemUIMode(
        visible ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  /// يقلب الصفحة مع القارئ، ما دام المستخدم على صفحة التلاوة أو التي قبلها.
  void _followAudio() {
    final q = _quran;
    if (q == null || !_audio.isPlaying || _audio.currentSurah == 0) return;
    final page = q.ayah(_audio.currentSurah, _audio.currentAyah).pageNumber;
    if (page == _page + 1) {
      _pages!.animateToPage(page - 1,
          duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  void _onPageChanged(int index) {
    setState(() => _page = index + 1);
    ReadingProgress.saveLast(_page);
    _khatma.open(_page);
  }

  Ayah get _first => _quran!.page(_page).first;

  void _openPlayer([Ayah? from]) {
    _intro?.cancel();
    final start = from ?? _first;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => QuranAudioPlayer(
        start: start,
        ayahCount: _quran!.surahs[start.surahNumber - 1].ayahCount,
        autoPlay: from != null,
      ),
    );
  }

  void _ayahMenu(Ayah a) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        Widget item(IconData icon, String label, VoidCallback action) =>
            RowTile(
                icon: icon,
                title: label,
                trailing: const SizedBox.shrink(),
                onTap: () {
                  Navigator.pop(ctx);
                  action();
                });
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${a.surahName}، الآية ${ar(a.numberInSurah)}',
                style: TextStyle(
                    fontFamily: kDisplayFont, wordSpacing: 4,
                    fontSize: 20,
                    color: ctx.palette.ink)),
            const SizedBox(height: 6),
            item(Icons.play_arrow_rounded, 'استمع من هنا', () => _openPlayer(a)),
            item(Icons.menu_book_outlined, 'التفسير',
                () => showTafsir(context, _quran!, a)),
            item(Icons.psychology_outlined, 'احفظ من هنا',
                () => Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => MemorizeScreen(start: a)))),
            item(Icons.ios_share_rounded, 'شارك الآية صورة',
                () => shareAyah(context, a)),
            item(Icons.copy_rounded, 'انسخ الآية', () {
              Clipboard.setData(ClipboardData(text: ayahAsText(a)));
              showMessage(context, 'نُسخت الآية');
            }),
            const SizedBox(height: 8),
          ]),
        );
      },
    );
  }

  Future<void> _goToPage() async {
    _intro?.cancel();
    final ctrl = TextEditingController();
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('انتقال إلى صفحة'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          // لوحة المفاتيح قد تكتب أرقاماً لاتينية
          inputFormatters: [
            TextInputFormatter.withFunction((_, v) => v.copyWith(text: ar(v.text))),
          ],
          decoration: InputDecoration(hintText: 'من ${ar(1)} إلى ${ar(604)}'),
          onSubmitted: (v) => Navigator.pop(ctx, _parsePage(v)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, _parsePage(ctrl.text)),
              child: const Text('انتقال')),
        ],
      ),
    );
    if (n != null) _pages!.jumpToPage(n - 1);
  }

  static int? _parsePage(String input) {
    final latin = input.trim().replaceAllMapped(
        RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x0660}');
    final n = int.tryParse(latin);
    return n?.clamp(1, QuranApi.totalPages);
  }

  void _readerOptions() {
    _intro?.cancel();
    showModalBottomSheet<void>(
      context: context,
      barrierColor: Colors.transparent, // لتظهر الصفحة وهي تتغير
      builder: (_) => const ReaderOptions(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // تثبيت الهوامش: إخفاء شريط النظام لا يجب أن يعيد ترتيب الصفحة
    final view = MediaQuery.viewPaddingOf(context);
    final kept = _safeArea ??= view;
    final safe = view.top > kept.top || view.bottom > kept.bottom
        ? _safeArea = view
        : kept;
    final settings = context.watch<ReaderSettings>();
    final c = settings.paper.resolve(Theme.of(context).brightness);
    final quran = _quran;

    return AnnotatedRegion(
      value: overlayFor(c.brightness),
      child: Theme(
        data: buildTheme(c.brightness),
        child: Scaffold(
          backgroundColor: c.paper,
          body: _failed
              ? MessageView(
                  icon: Icons.error_outline_rounded,
                  text: 'تعذّر فتح المصحف.',
                  action: 'إعادة المحاولة',
                  onAction: () {
                    setState(() => _failed = false);
                    _load();
                  })
              : quran == null
                  ? const SizedBox.shrink()
                  : Stack(children: [
                      GestureDetector(
                        onTap: () => _setTools(!_tools),
                        child: NotificationListener<ScrollStartNotification>(
                          onNotification: (n) {
                            if (n.dragDetails != null) _setTools(false);
                            return false;
                          },
                          child: PageView.builder(
                            controller: _pages,
                            itemCount: QuranApi.totalPages,
                            allowImplicitScrolling: true,
                            onPageChanged: _onPageChanged,
                            itemBuilder: (_, i) =>
                                _buildPage(quran, i + 1, settings, c, safe),
                          ),
                        ),
                      ),
                      _topBar(c),
                      _bottomBar(c),
                    ]),
        ),
      ),
    );
  }

  Widget _buildPage(Quran quran, int number, ReaderSettings settings,
      ReaderColors c, EdgeInsets safe) {
    final ayahs = quran.page(number);
    return Selector<QuranAudioService, (int, int)?>(
      selector: (_, a) => a.currentSurah > 0 &&
              ayahs.any((x) =>
                  x.surahNumber == a.currentSurah &&
                  x.numberInSurah == a.currentAyah)
          ? (a.currentSurah, a.currentAyah)
          : null,
      builder: (_, playing, _) => ValueListenableBuilder(
        valueListenable: ReadingProgress.bookmark,
        builder: (_, bookmark, _) => MushafPage(
          number: number,
          ayahs: ayahs,
          colors: c,
          fontSize: settings.fitPage ? null : settings.fontSize,
          highlight: playing,
          bookmarked: bookmark == number,
          safeArea: safe,
          onAyahLongPress: _ayahMenu,
        ),
      ),
    );
  }

  Widget _bar({required bool top, required ReaderColors c, required Widget child}) =>
      Positioned(
        top: top ? 0 : null,
        bottom: top ? null : 0,
        left: 0,
        right: 0,
        child: IgnorePointer(
          ignoring: !_tools,
          child: AnimatedSlide(
            offset: _tools ? Offset.zero : Offset(0, top ? -1 : 1),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: Material(
              color: c.tint,
              child: SafeArea(top: top, bottom: !top, child: child),
            ),
          ),
        ),
      );

  Widget _topBar(ReaderColors c) {
    final a = _first;
    return _bar(
      top: true,
      c: c,
      child: SizedBox(
        height: 58,
        child: Row(children: [
          BackButton(color: c.ink),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('سورة ${a.surahName}',
                      maxLines: 1,
                      style: TextStyle(
                          fontFamily: kDisplayFont, wordSpacing: 4,
                          fontSize: 19, height: 1.3, color: c.ink)),
                  Text(
                      'الجزء ${ar(a.juzNumber)}، الحزب ${ar((a.hizbQuarter - 1) ~/ 4 + 1)}',
                      style: TextStyle(fontSize: 12, color: c.muted)),
                ]),
          ),
          ValueListenableBuilder(
            valueListenable: ReadingProgress.bookmark,
            builder: (_, b, _) => IconButton(
              tooltip: b == _page ? 'إزالة العلامة' : 'ضع علامة هنا',
              onPressed: () {
                HapticFeedback.lightImpact();
                ReadingProgress.toggleBookmark(_page);
              },
              icon: Icon(
                  b == _page
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: b == _page ? c.mark : c.ink),
            ),
          ),
          IconButton(
              tooltip: 'الخط ولون الصفحة',
              onPressed: _readerOptions,
              icon: Icon(Icons.text_fields_rounded, color: c.ink)),
          const SizedBox(width: 4),
        ]),
      ),
    );
  }

  Widget _bottomBar(ReaderColors c) => _bar(
        top: false,
        c: c,
        child: SizedBox(
          height: 62,
          child: Row(children: [
            const SizedBox(width: 6),
            Selector<QuranAudioService, bool>(
              selector: (_, a) => a.isPlaying,
              builder: (_, playing, _) => IconButton(
                  tooltip: 'التلاوة',
                  onPressed: _openPlayer,
                  icon: Icon(
                      playing
                          ? Icons.graphic_eq_rounded
                          : Icons.play_circle_outline_rounded,
                      size: 30,
                      color: c.mark)),
            ),
            Expanded(
              child: Slider(
                value: _page.toDouble(),
                min: 1,
                max: QuranApi.totalPages.toDouble(),
                activeColor: c.mark,
                onChanged: (v) => _pages!.jumpToPage(v.round() - 1),
              ),
            ),
            TextButton(
              onPressed: _goToPage,
              child: Text('صفحة ${ar(_page)} من ${ar(604)}',
                  style: TextStyle(color: c.ink, fontSize: 15)),
            ),
            const SizedBox(width: 6),
          ]),
        ),
      );
}

/// ورق الصفحة وحجم الخط. تُستخدم في القارئ وفي الإعدادات.
class ReaderOptions extends StatelessWidget {
  const ReaderOptions({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ReaderSettings>();
    final p = context.palette;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                for (final (i, paper) in ReaderPaper.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: _PaperChoice(paper, selected: s.paper == paper)),
                ],
              ]),
              const SizedBox(height: 14),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('ملء الصفحة تلقائياً'),
                subtitle: Text('أكبر خط تظهر به الصفحة كاملة بلا تمرير',
                    style: TextStyle(fontSize: 13, color: p.muted)),
                value: s.fitPage,
                onChanged: (v) => s.update(fitPage: v),
              ),
              Row(children: [
                Text('أ', style: TextStyle(fontSize: 16, color: p.muted)),
                Expanded(
                  child: Slider(
                    value: s.fontSize,
                    min: ReaderSettings.minSize,
                    max: ReaderSettings.maxSize,
                    divisions: 13,
                    onChanged: (v) => s.update(fontSize: v, fitPage: false),
                  ),
                ),
                Text('أ', style: TextStyle(fontSize: 28, color: p.muted)),
              ]),
            ]),
      ),
    );
  }
}

class _PaperChoice extends StatelessWidget {
  final ReaderPaper paper;
  final bool selected;
  const _PaperChoice(this.paper, {required this.selected});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = paper.resolve(Theme.of(context).brightness);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: () => context.read<ReaderSettings>().update(paper: paper),
        child: Column(children: [
          Container(
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.paper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: selected ? p.primary : p.line, width: selected ? 2 : 1),
            ),
            child: paper == ReaderPaper.auto
                ? Icon(Icons.brightness_auto_outlined, color: c.ink)
                : Text('ٱللَّه',
                    style: TextStyle(
                        fontFamily: kQuranFont, fontSize: 17, color: c.ink)),
          ),
          const SizedBox(height: 4),
          Text(paper.label,
              style: TextStyle(
                  fontSize: 13, color: selected ? p.primary : p.muted)),
        ]),
      ),
    );
  }
}

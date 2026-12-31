import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../models/models.dart';
import '../services/reader_settings.dart';
import 'kit.dart';

const _lineHeight = 2.05;
/// نص الآية الأولى من الفاتحة كما في ملف المصحف.
const kBasmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

/// آيات متتالية من سورة واحدة داخل الصفحة.
class _Block {
  final List<Ayah> ayahs;
  _Block(this.ayahs);

  bool get opens => ayahs.first.numberInSurah == 1;
  int get surah => ayahs.first.surahNumber;
  bool get hasBasmala => opens && surah != 1 && surah != 9;

  static List<_Block> split(List<Ayah> page) {
    final blocks = <_Block>[];
    for (final a in page) {
      if (blocks.isEmpty || blocks.last.surah != a.surahNumber) {
        blocks.add(_Block([]));
      }
      blocks.last.ayahs.add(a);
    }
    return blocks;
  }

  /// علامة نهاية الآية U+06DD ترسم الرقم داخلها بخط المصحف نفسه.
  static String marker(Ayah a) => '\u00A0\u06DD${ar(a.numberInSurah)} ';

  TextSpan span(double size, ReaderColors c, {int? highlight}) => TextSpan(
        style: TextStyle(
            fontFamily: kQuranFont,
            fontSize: size,
            height: _lineHeight,
            color: c.ink),
        children: [
          for (final a in ayahs) ...[
            TextSpan(
                text: a.displayText,
                style: a.numberInSurah == highlight
                    ? TextStyle(backgroundColor: c.tint)
                    : null),
            TextSpan(text: marker(a), style: TextStyle(color: c.mark)),
          ],
        ],
      );

  Ayah ayahAt(int offset) {
    var end = 0;
    for (final a in ayahs) {
      end += a.displayText.length + marker(a).length;
      if (offset < end) return a;
    }
    return ayahs.last;
  }
}

/// صفحة مصحف واحدة: ترويسة، نص، ورقم الصفحة.
class MushafPage extends StatelessWidget {
  final int number;
  final List<Ayah> ayahs;
  final ReaderColors colors;

  /// null: يُختار أكبر حجم يملأ الصفحة بلا تمرير.
  final double? fontSize;
  final (int, int)? highlight;
  final bool bookmarked;
  final EdgeInsets safeArea;
  final void Function(Ayah)? onAyahLongPress;

  const MushafPage({
    super.key,
    required this.number,
    required this.ayahs,
    required this.colors,
    this.fontSize,
    this.highlight,
    this.bookmarked = false,
    this.safeArea = EdgeInsets.zero,
    this.onAyahLongPress,
  });

  static const _bannerHeight = 58.0;
  static final _fitCache = <(int, Size), double>{};

  /// أكبر حجم خط تتسع به الصفحة. يُقدَّر من طول النص ثم يُتحقق منه بقياس حقيقي،
  /// فيكفي قياسان أو ثلاثة بدل البحث بالتجربة.
  static double _fit(int page, List<_Block> blocks, Size box) =>
      _fitCache[(page, box)] ??= () {
        final maxSize = box.width * .072;
        final painters = [
          for (final b in blocks)
            TextPainter(
                text: b.span(20, ReaderPaper.day.resolve(Brightness.light)),
                textDirection: TextDirection.rtl)
              ..layout(),
        ];
        final unit = [for (final t in painters) t.width / 20];
        for (final t in painters) {
          t.dispose();
        }
        double estimate(double f) {
          var h = 0.0;
          for (final (i, b) in blocks.indexed) {
            if (b.opens) h += _bannerHeight;
            final lines = (unit[i] * f / box.width).ceil() + (b.hasBasmala ? 1 : 0);
            h += lines * f * _lineHeight;
          }
          return h;
        }

        var f = maxSize;
        while (f > 12 && estimate(f) > box.height) {
          f -= .25;
        }
        double measured(double f) {
          var h = 0.0;
          for (final b in blocks) {
            if (b.opens) h += _bannerHeight;
            if (b.hasBasmala) h += f * _lineHeight;
            final t = TextPainter(
                text: b.span(f, ReaderPaper.day.resolve(Brightness.light)),
                textAlign: TextAlign.justify,
                textDirection: TextDirection.rtl)
              ..layout(maxWidth: box.width);
            h += t.height;
            t.dispose();
          }
          return h;
        }

        while (f > 12 && measured(f) > box.height) {
          f -= .35;
        }
        return f;
      }();

  @override
  Widget build(BuildContext context) {
    final blocks = _Block.split(ayahs);
    final first = ayahs.first;
    final small = TextStyle(fontSize: 13, color: colors.muted);
    return ColoredBox(
      color: colors.paper,
      child: Stack(children: [
        Padding(
          padding: safeArea + const EdgeInsets.symmetric(horizontal: 18),
          child: Column(children: [
            SizedBox(
              height: 34,
              child: Row(children: [
                Expanded(child: Text('سورة ${first.surahName}', style: small)),
                QuranDigits('الجزء ${ar(first.juzNumber)}', style: small),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                final size =
                    fontSize ?? max(_fit(number, blocks, box.biggest), 15.0);
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final b in blocks) ...[
                          if (b.opens) _SurahBanner(b.ayahs.first.surahName, colors),
                          if (b.hasBasmala)
                            Text(kBasmala,
                                textAlign: TextAlign.center,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                    fontFamily: kQuranFont,
                                    fontSize: size,
                                    height: _lineHeight,
                                    color: colors.ink)),
                          _BlockText(b, size, colors,
                              centered: number <= 2,
                              highlight:
                                  highlight?.$1 == b.surah ? highlight!.$2 : null,
                              onLongPress: onAyahLongPress),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
            SizedBox(
              height: 34,
              child: Center(
                  child: QuranDigits(ar(number),
                      style: small.copyWith(
                          fontSize: 15, fontWeight: FontWeight.w600))),
            ),
          ]),
        ),
        if (bookmarked)
          PositionedDirectional(
            top: 0,
            start: 26,
            child: CustomPaint(
                size: Size(18, safeArea.top + 12),
                painter: _RibbonPainter(colors.mark)),
          ),
      ]),
    );
  }
}

class _BlockText extends StatefulWidget {
  final _Block block;
  final double size;
  final ReaderColors colors;
  final bool centered;
  final int? highlight;
  final void Function(Ayah)? onLongPress;
  const _BlockText(this.block, this.size, this.colors,
      {required this.centered, this.highlight, this.onLongPress});

  @override
  State<_BlockText> createState() => _BlockTextState();
}

class _BlockTextState extends State<_BlockText> {
  final _key = GlobalKey();

  @override
  Widget build(BuildContext context) => GestureDetector(
        onLongPressStart: widget.onLongPress == null
            ? null
            : (d) {
                final r = _key.currentContext!.findRenderObject() as RenderParagraph;
                widget.onLongPress!(widget.block
                    .ayahAt(r.getPositionForOffset(d.localPosition).offset));
              },
        child: RichText(
          key: _key,
          textDirection: TextDirection.rtl,
          textAlign: widget.centered ? TextAlign.center : TextAlign.justify,
          text: widget.block.span(widget.size, widget.colors,
              highlight: widget.highlight),
        ),
      );
}

class _SurahBanner extends StatelessWidget {
  final String name;
  final ReaderColors c;
  const _SurahBanner(this.name, this.c);

  @override
  Widget build(BuildContext context) => Container(
        height: MushafPage._bannerHeight - 12,
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: CustomPaint(
          painter: _BannerPainter(c),
          child: Center(
            child: Text('سورة $name',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                    fontFamily: kDisplayFont, wordSpacing: 4,
                    fontSize: 21, height: 1.3, color: c.mark)),
          ),
        ),
      );
}

/// إطار اسم السورة: مستطيل بطرفين مدبّبين ونجمتين.
class _BannerPainter extends CustomPainter {
  final ReaderColors c;
  const _BannerPainter(this.c);

  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height, k = h / 2;
    final frame = Path()
      ..moveTo(0, k)
      ..lineTo(k, 0)
      ..lineTo(s.width - k, 0)
      ..lineTo(s.width, k)
      ..lineTo(s.width - k, h)
      ..lineTo(k, h)
      ..close();
    canvas.drawPath(frame, Paint()..color = c.tint);
    canvas.drawPath(
        frame,
        Paint()
          ..color = c.mark.withValues(alpha: .55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    for (final x in [k * 1.35, s.width - k * 1.35]) {
      canvas.drawPath(khatamPath(Offset(x, k), k * .42),
          Paint()..color = c.mark.withValues(alpha: .8));
    }
  }

  @override
  bool shouldRepaint(_BannerPainter old) => old.c != c;
}

class _RibbonPainter extends CustomPainter {
  final Color color;
  const _RibbonPainter(this.color);
  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(
      Path()
        ..lineTo(0, s.height)
        ..lineTo(s.width / 2, s.height - 8)
        ..lineTo(s.width, s.height)
        ..lineTo(s.width, 0)
        ..close(),
      Paint()..color = color);
  @override
  bool shouldRepaint(_RibbonPainter old) => old.color != color;
}

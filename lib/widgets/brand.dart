import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_format.dart';

/// نجمة ثمانية من تقاطع مربعين (الهندسة نفسها في tool/icon/build.py).
Path khatamPath(Offset c, double r) {
  final inner = r * cos(pi / 4) / cos(pi / 8);
  return Path()
    ..addPolygon([
      for (var i = 0; i < 16; i++)
        c + Offset(sin(i * pi / 8), -cos(i * pi / 8)) * (i.isEven ? r : inner),
    ], true);
}

Path _nichePath(Offset c, double r) {
  final w = r * .30, spring = c.dy - r * .05;
  return Path()
    ..moveTo(c.dx - w, c.dy + r * .50)
    ..lineTo(c.dx - w, spring)
    ..quadraticBezierTo(c.dx - w, spring - r * .27, c.dx, c.dy - r * .52)
    ..quadraticBezierTo(c.dx + w, spring - r * .27, c.dx + w, spring)
    ..lineTo(c.dx + w, c.dy + r * .50)
    ..close();
}

/// الشعار: نجمة، محراب، وسراج.
class LogoMark extends StatelessWidget {
  final double size;
  final Color color;
  const LogoMark({super.key, this.size = 40, this.color = Colors.white});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LogoPainter(color));
}

class _LogoPainter extends CustomPainter {
  final Color color;
  const _LogoPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    canvas.drawPath(
        // المحراب كله داخل النجمة، فيفرّغه evenOdd. (Path.combine لا يفرّغه على الويب)
        khatamPath(c, r)
          ..addPath(_nichePath(c, r), Offset.zero)
          ..fillType = PathFillType.evenOdd,
        Paint()..color = color);
    final q = r * .115, y = c.dy + r * .12;
    canvas.drawPath(
        Path()
          ..addPolygon([
            Offset(c.dx, y - q * 1.5), Offset(c.dx + q, y),
            Offset(c.dx, y + q * 1.5), Offset(c.dx - q, y),
          ], true),
        Paint()..color = kSaffron);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color;
}

/// رقم داخل نجمة ثمانية: ترقيم السور والأجزاء.
class StarNumber extends StatelessWidget {
  final int number;
  final double size;
  final bool filled;
  const StarNumber(this.number, {super.key, this.size = 42, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _StarPainter(filled ? p.primary : p.tint),
        child: Center(
          child: Text(ar(number),
              style: TextStyle(
                  fontSize: size * .36,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: filled
                      ? Theme.of(context).colorScheme.onPrimary
                      : p.primary)),
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  final Color color;
  const _StarPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      khatamPath(size.center(Offset.zero), size.width / 2),
      Paint()..color = color);
  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}

/// بلاط القاشاني: نجوم متجاورة يتكوّن بينها الصليب المتقاطع.
class TilePattern extends CustomPainter {
  final Color color;
  final double cell;
  const TilePattern(this.color, {this.cell = 56});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final path = Path();
    for (var y = 0.0; y < size.height + cell; y += cell) {
      for (var x = size.width / 2 % cell - cell; x < size.width + cell; x += cell) {
        path.addPath(khatamPath(Offset(x, y), cell / 2), Offset.zero);
      }
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(TilePattern old) => old.color != color || old.cell != cell;
}

/// ظل مدينة قديمة: قبة ومئذنتان وبيوت.
class Skyline extends CustomPainter {
  final Color color;
  final bool lanterns;
  const Skyline(this.color, {this.lanterns = false});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width, h = size.height;
    final p = Path();
    void box(double x, double width, double height) =>
        p.addRect(Rect.fromLTWH(x * w, h - height * h, width * w, height * h));
    void dome(double cx, double base, double r) {
      final x = cx * w, y = h - base * h, rr = r * w;
      p.addPath(
          Path()
            ..moveTo(x - rr, y)
            ..cubicTo(x - rr * 1.1, y - rr * .85, x - rr * .3, y - rr * 1.05,
                x, y - rr * 1.45)
            ..cubicTo(x + rr * .3, y - rr * 1.05, x + rr * 1.1, y - rr * .85,
                x + rr, y)
            ..close(),
          Offset.zero);
      p.addRect(Rect.fromLTWH(x - .8, y - rr * 1.45 - 7, 1.6, 8));
    }

    void minaret(double cx, double height) {
      box(cx - .011, .022, height * .74);
      box(cx - .018, .036, height * .03 + .02);
      p.addRect(Rect.fromLTWH((cx - .019) * w, h - height * .74 * h, .038 * w, 3));
      box(cx - .008, .016, height * .88);
      dome(cx, height * .88, .011);
    }

    for (final (x, width, height) in const [
      (0.0, .10, .26), (.09, .07, .38), (.15, .09, .22), (.23, .08, .34),
      (.30, .40, .40), (.69, .08, .30), (.76, .10, .24), (.85, .07, .36),
      (.91, .09, .27),
    ]) {
      box(x, width, height);
    }
    dome(.5, .40, .105);
    dome(.36, .40, .04);
    dome(.64, .40, .04);
    dome(.125, .38, .028);
    dome(.885, .36, .028);
    minaret(.27, .98);
    minaret(.73, .98);
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(Skyline old) => old.color != color;
}

/// فوانيس معلّقة من أعلى الشاشة، لرمضان والعيد.
class Lanterns extends CustomPainter {
  /// بلا الفانوس الصغير الأيمن، حيث يكون التاريخ خلفه.
  final bool clearDate;
  const Lanterns({this.clearDate = false});

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, drop, s) in const [
      (.07, .52, 1.0), (.17, .30, .72), (.84, .34, .72), (.94, .58, 1.0),
    ]) {
      if (clearDate && x == .84) continue;
      final cx = x * size.width, top = drop * size.height, u = 11.0 * s;
      final line = Paint()
        ..color = Colors.white.withValues(alpha: .35)
        ..strokeWidth = 1;
      canvas.drawLine(Offset(cx, 0), Offset(cx, top - u), line);
      canvas.drawCircle(
          Offset(cx, top + u * 1.2),
          u * 2.6,
          Paint()
            ..shader = RadialGradient(colors: [
              kSaffron.withValues(alpha: .35),
              kSaffron.withValues(alpha: 0),
            ]).createShader(Rect.fromCircle(
                center: Offset(cx, top + u * 1.2), radius: u * 2.6)));
      final body = Path()
        ..addPolygon([
          Offset(cx, top - u), Offset(cx + u * .7, top), Offset(cx - u * .7, top),
        ], true)
        ..addPolygon([
          Offset(cx - u * .7, top), Offset(cx + u * .7, top),
          Offset(cx + u, top + u * 1.1), Offset(cx + u * .55, top + u * 2.3),
          Offset(cx - u * .55, top + u * 2.3), Offset(cx - u, top + u * 1.1),
        ], true);
      canvas.drawPath(body, Paint()..color = kSaffron);
      canvas.drawPath(_nichePath(Offset(cx, top + u * 1.15), u * 1.35),
          Paint()..color = const Color(0xFFFFE9BE));
    }
  }

  @override
  bool shouldRepaint(Lanterns old) => old.clearDate != clearDate;
}

import 'dart:math';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:provider/provider.dart';
import '../services/prayer_state.dart';
import '../widgets/kit.dart';
import 'city_picker.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  final _events = FlutterCompass.events;
  bool _aligned = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final loc = context.watch<PrayerState>().location;
    return Scaffold(
      appBar: AppBar(title: const Text('القبلة')),
      body: loc == null
          ? MessageView(
              icon: Icons.explore_outlined,
              text: 'حدّد مدينتك لنعرف اتجاه القبلة منها.',
              action: 'تحديد المدينة',
              onAction: () => pickCity(context))
          : StreamBuilder<CompassEvent>(
              stream: _events,
              builder: (context, snap) {
                final qibla = Qibla(Coordinates(loc.lat, loc.lng)).direction;
                final heading = snap.data?.heading;
                final turn = heading == null
                    ? null
                    : (qibla - heading + 540) % 360 - 180;
                final aligned = turn != null && turn.abs() < 4;
                if (aligned && !_aligned) HapticFeedback.mediumImpact();
                _aligned = aligned;
                final poor = (snap.data?.accuracy ?? 0) > 30;
                return ListView(padding: kPagePadding, children: [
                  const SizedBox(height: 12),
                  Text(
                      turn == null
                          ? 'القبلة على ${ar(qibla.round())}° من الشمال'
                          : aligned
                              ? 'أنت باتجاه القبلة'
                              : 'در ${turn > 0 ? 'يميناً' : 'يساراً'} ${ar(turn.abs().round())}°',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: kDisplayFont, wordSpacing: 4,
                          fontSize: 30,
                          color: aligned ? p.primary : p.ink)),
                  const SizedBox(height: 26),
                  Center(
                    child: SizedBox.square(
                      dimension: min(MediaQuery.sizeOf(context).width * .8, 330),
                      child: CustomPaint(
                        painter: _CompassPainter(
                            heading: heading ?? 0,
                            qibla: qibla,
                            aligned: aligned,
                            p: p),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                      heading == null
                          ? 'لا تصل قراءة من بوصلة هذا الجهاز. السهم يفترض أن أعلى الشاشة هو الشمال.'
                          : poor
                              ? 'دقة البوصلة ضعيفة. حرّك الهاتف على شكل الرقم ٨ وأبعده عن المعادن.'
                              : 'ضع الهاتف مستوياً، بعيداً عن المعادن والمغناطيس.',
                      textAlign: TextAlign.center,
                      style: TextStyle(height: 1.8, color: p.muted)),
                ]);
              },
            ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double heading, qibla;
  final bool aligned;
  final Palette p;
  const _CompassPainter(
      {required this.heading, required this.qibla, required this.aligned, required this.p});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = p.surface);
    canvas.drawCircle(
        c, r - .5,
        Paint()
          ..color = aligned ? p.primary : p.line
          ..style = PaintingStyle.stroke
          ..strokeWidth = aligned ? 4 : 1);
    Offset at(double deg, double radius) {
      final a = (deg - 90) * pi / 180;
      return c + Offset(cos(a), sin(a)) * radius;
    }

    final tick = Paint()
      ..color = p.muted.withValues(alpha: .6)
      ..strokeWidth = 1.5;
    for (var d = 0; d < 360; d += 15) {
      canvas.drawLine(
          at(d - heading, r - 8), at(d - heading, r - (d % 90 == 0 ? 20 : 14)), tick);
    }
    for (final (d, label) in const [
      (0.0, 'شمال'), (90.0, 'شرق'), (180.0, 'جنوب'), (270.0, 'غرب'),
    ]) {
      final t = TextPainter(
          text: TextSpan(
              text: label,
              style: TextStyle(
                  fontFamily: kTextFont,
                  fontSize: 14,
                  color: d == 0 ? p.accent : p.muted)),
          textDirection: TextDirection.rtl)
        ..layout();
      t.paint(canvas, at(d - heading, r - 38) - Offset(t.width / 2, t.height / 2));
      t.dispose();
    }
    final star = khatamPath(c, r * .40);
    canvas.drawPath(star, Paint()..color = aligned ? p.primary : p.tint);
    // السهم من مركز النجمة إلى جهة القبلة
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate((qibla - heading) * pi / 180);
    canvas.drawPath(
        Path()
          ..moveTo(0, -r * .70)
          ..lineTo(r * .085, -r * .10)
          ..lineTo(0, -r * .16)
          ..lineTo(-r * .085, -r * .10)
          ..close(),
        Paint()..color = kSaffron);
    // الكعبة عند طرف السهم
    final k = Rect.fromCenter(center: Offset(0, -r * .80), width: r * .13, height: r * .13);
    canvas.drawRect(k, Paint()..color = const Color(0xFF15181A));
    canvas.drawRect(Rect.fromLTWH(k.left, k.top + k.height * .26, k.width, k.height * .14),
        Paint()..color = kSaffron);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CompassPainter o) =>
      o.heading != heading || o.qibla != qibla || o.aligned != aligned || o.p != p;
}

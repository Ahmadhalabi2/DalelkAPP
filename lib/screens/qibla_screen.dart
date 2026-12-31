import 'dart:math';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../services/compass_service.dart';
import '../services/location_service.dart';
import '../services/prayer_state.dart';
import '../widgets/kit.dart';
import 'city_picker.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  (double, double)? _gps; // موقع الجهاز الفعلي، يسبق المدينة المختارة
  bool _locating = false;
  LocationFailure? _failure;
  (double, double)? _streamAt;
  Stream<CompassReading>? _compass;
  bool _aligned = false;

  @override
  void initState() {
    super.initState();
    _locateIfAllowed();
  }

  Future<void> _locateIfAllowed() async {
    try {
      if (await LocationService.allowed) await _locate();
    } catch (e) {
      debugPrint('Location check failed: $e');
    }
  }

  Future<void> _locate() async {
    if (!mounted || _locating) return;
    setState(() {
      _locating = true;
      _failure = null;
    });
    LocationFailure? failure;
    try {
      final pos = await LocationService.position();
      _gps = (pos.latitude, pos.longitude);
    } on LocationFailure catch (e) {
      failure = e;
    } catch (e) {
      debugPrint('Qibla location failed: $e');
      failure = const LocationFailure('تعذّر تحديد موقعك الآن.');
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      _failure = failure;
    });
    // لم يختر مدينة بعد: الموقع نفسه يفيد المواقيت والتنبيهات
    final prayer = context.read<PrayerState>();
    if (_gps != null && prayer.location == null) {
      try {
        await prayer.setLocation(await LocationService.locate());
      } catch (e) {
        debugPrint('Saving location failed: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<PrayerState>().location;
    final at = _gps ?? (saved == null ? null : (saved.lat, saved.lng));
    if (at != null && at != _streamAt) {
      _streamAt = at;
      _compass = compassAt(at.$1, at.$2);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('القبلة')),
      body: at == null
          ? ListView(padding: kPagePadding, children: [
              MessageView(
                  icon: Icons.explore_outlined,
                  text: _failure?.message ??
                      'نحتاج موقعك لنعرف اتجاه القبلة. يُحسب على جهازك ولا يُرسل لأحد.',
                  action: _locating ? 'يحدّد موقعك…' : 'استخدم موقعي الحالي',
                  onAction: _locate),
              TextButton(
                  onPressed: () => pickCity(context),
                  child: const Text('أو اختر مدينتك')),
            ])
          : StreamBuilder<CompassReading>(
              stream: _compass,
              builder: (context, snap) => _body(at, saved?.city ?? '', snap.data)),
    );
  }

  Widget _body((double, double) at, String city, CompassReading? c) {
    final p = context.palette;
    final qibla = Qibla(Coordinates(at.$1, at.$2)).direction;
    final turn = c == null ? null : (qibla - c.heading + 540) % 360 - 180;
    final facing = turn != null && turn.abs() < 4;
    final aligned = facing && c!.reliable;
    if (aligned && !_aligned) HapticFeedback.mediumImpact();
    _aligned = aligned;
    return ListView(padding: kPagePadding, children: [
      const SizedBox(height: 8),
      Text(
          turn == null
              ? 'القبلة على ${ar(qibla.round())}° من الشمال'
              : facing
                  ? (aligned ? 'أنت باتجاه القبلة' : 'باتجاه القبلة تقريباً')
                  : 'در ${turn > 0 ? 'يميناً' : 'يساراً'} ${ar(turn.abs().round())}°',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontFamily: kDisplayFont, wordSpacing: 4,
              fontSize: 30,
              color: aligned ? p.primary : p.ink)),
      const SizedBox(height: 20),
      Center(
        child: SizedBox.square(
          dimension: min(MediaQuery.sizeOf(context).width * .8, 330),
          child: CustomPaint(
            painter: _CompassPainter(
                heading: c?.heading ?? 0, qibla: qibla, aligned: aligned, p: p),
          ),
        ),
      ),
      const SizedBox(height: 22),
      if (c == null || !c.reliable)
        AppCard(
          color: p.tint,
          child: Row(children: [
            Icon(Icons.warning_amber_rounded, color: p.accent),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                  c == null
                      ? 'لا تصل قراءة من بوصلة هذا الجهاز. السهم يفترض أن أعلى الشاشة هو الشمال.'
                      : c.disturbed
                          ? 'يوجد معدن أو مغناطيس قريب يشوّش البوصلة. أبعد الهاتف عنه وانزع الغطاء المغناطيسي.'
                          : 'البوصلة تحتاج معايرة، فالاتجاه قد يكون خاطئاً. حرّك الهاتف في الهواء على شكل الرقم ٨ عدة مرات حتى تختفي هذه الرسالة.',
                  style: TextStyle(height: 1.7, color: p.ink)),
            ),
          ]),
        )
      else
        Text('ضع الهاتف مستوياً ودر حتى يشير السهم إلى أعلى الشاشة.',
            textAlign: TextAlign.center,
            style: TextStyle(height: 1.8, color: p.muted)),
      const SizedBox(height: 12),
      TileGroup(children: [
        RowTile(
          icon: _gps == null ? Icons.location_city_rounded : Icons.my_location_rounded,
          title: _locating
              ? 'يحدّد موقعك…'
              : _gps != null
                  ? 'محسوبة من موقعك الحالي'
                  : 'محسوبة من ${city.isEmpty ? 'آخر موقع محفوظ' : city}',
          subtitle: _failure?.message ??
              (_gps == null ? 'اضغط لاستخدام موقعك الحالي' : 'اضغط للتحديث'),
          onTap: _failure?.needsSettings ?? false
              ? Geolocator.openAppSettings
              : _locate,
        ),
      ]),
    ]);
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

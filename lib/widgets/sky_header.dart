import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/hijri_service.dart';
import '../services/prayer_state.dart';
import '../services/prayer_times_service.dart';
import 'kit.dart';

/// ألوان السماء حسب وقت الصلاة الحالي. داكنة بما يكفي ليبقى النص الأبيض مقروءاً.
List<Color> skyColors(DailyPrayers? p, DateTime now) {
  const night = [Color(0xFF07151F), Color(0xFF123F4E)];
  const dawn = [Color(0xFF13294A), Color(0xFF6E5E86)];
  const day = [Color(0xFF0D4F68), Color(0xFF25808F)];
  const afternoon = [Color(0xFF17505F), Color(0xFF9A6535)];
  const dusk = [Color(0xFF241F47), Color(0xFF9A4A3D)];
  if (p == null) return now.hour >= 6 && now.hour < 18 ? day : night;
  if (now.isBefore(p.fajr) || !now.isBefore(p.isha)) return night;
  if (now.isBefore(p.sunrise)) return dawn;
  if (now.isBefore(p.asr)) return day;
  if (now.isBefore(p.maghrib)) return afternoon;
  return dusk;
}

/// رأس الرئيسية والصلاة: سماء اللحظة، الصلاة القادمة، وقوس اليوم بصلواته الخمس.
class SkyHeader extends StatelessWidget {
  final Widget top;
  final VoidCallback onPickLocation;
  final VoidCallback? onTap;
  const SkyHeader(
      {super.key, required this.top, required this.onPickLocation, this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<PrayerState>();
    final season = Season.at(s.now).kind;
    final festive = season == SeasonKind.ramadan || season == SeasonKind.eidFitr;
    final next = s.next;
    return DefaultTextStyle.merge(
      style: const TextStyle(color: Colors.white),
      child: IconTheme.merge(
        data: const IconThemeData(color: Colors.white),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: skyColors(s.today, s.now),
            ),
          ),
          child: Stack(children: [
            Positioned(
              left: 0, right: 0, bottom: 0, height: 120,
              child: RepaintBoundary(
                child: CustomPaint(
                    painter: Skyline(Colors.black.withValues(alpha: .20))),
              ),
            ),
            if (festive)
              const Positioned(
                left: 0, right: 0, top: 0, height: 230,
                child: IgnorePointer(
                    child: RepaintBoundary(
                        child: CustomPaint(painter: Lanterns(clearDate: true)))),
              ),
            SafeArea(
              bottom: false,
              child: Column(children: [
                top,
                const SizedBox(height: 14),
                if (next == null)
                  _NoLocation(onPickLocation)
                else
                  InkWell(
                    onTap: onTap,
                    child: Column(children: [
                      Text(
                          season == SeasonKind.ramadan && next.key == 'المغرب'
                              ? 'الإفطار'
                              : next.key,
                          style: const TextStyle(
                              fontFamily: kDisplayFont, wordSpacing: 4,
                              fontSize: 46, height: 1.25)),
                      Text('بعد ${formatRemaining(next.value.difference(s.now), genitive: true)}',
                          style: const TextStyle(fontSize: 17, height: 1.5)),
                      const SizedBox(height: 10),
                      _DayArc(today: s.today!, now: s.now, next: next.key),
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _NoLocation extends StatelessWidget {
  final VoidCallback onPick;
  const _NoLocation(this.onPick);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 64),
        child: Column(children: [
          const Text('أين تصلّي اليوم؟',
              style: TextStyle(fontFamily: kDisplayFont, wordSpacing: 4, fontSize: 30)),
          const SizedBox(height: 6),
          const Text('حدّد مدينتك لتظهر المواقيت وتصلك تنبيهات الأذان.',
              textAlign: TextAlign.center, style: TextStyle(height: 1.7)),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onPick,
            style: FilledButton.styleFrom(
                backgroundColor: Colors.white, foregroundColor: kPetrol),
            icon: const Icon(Icons.place_outlined),
            label: const Text('تحديد المدينة'),
          ),
        ]),
      );
}

/// خمسة أعمدة للصلوات فوقها قوس، والشمس (أو القمر) في موضعها الحقيقي بينها.
class _DayArc extends StatelessWidget {
  final DailyPrayers today;
  final DateTime now;
  final String next;
  const _DayArc({required this.today, required this.now, required this.next});

  @override
  Widget build(BuildContext context) {
    final times = today.five.values.toList();
    // الموضع بالأعمدة: 0 = الفجر، 4 = العشاء
    var at = -.5;
    for (var i = 0; i < 5; i++) {
      if (now.isBefore(times[i])) break;
      at = i.toDouble();
      if (i < 4) {
        final span = times[i + 1].difference(times[i]).inSeconds;
        at += (now.difference(times[i]).inSeconds / span).clamp(0, 1);
      } else {
        at = 4.45;
      }
    }
    return Column(children: [
      SizedBox(
        height: 62,
        width: double.infinity,
        child: CustomPaint(
            painter: _ArcPainter(at,
                sun: !now.isBefore(today.sunrise) &&
                    now.isBefore(today.maghrib))),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(children: [
          for (final e in today.five.entries)
            Expanded(
              child: Opacity(
                opacity: e.key == next ? 1 : .82,
                child: Column(children: [
                  Text(e.key,
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: e.key == next
                              ? FontWeight.w600
                              : FontWeight.w400)),
                  Text(formatClock(e.value),
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: e.key == next
                              ? FontWeight.w600
                              : FontWeight.w400)),
                ]),
              ),
            ),
        ]),
      ),
    ]);
  }
}

class _ArcPainter extends CustomPainter {
  final double at;
  final bool sun;
  const _ArcPainter(this.at, {required this.sun});

  @override
  void paint(Canvas canvas, Size size) {
    Offset pos(double column) {
      final f = (column + .5) / 5; // من اليمين إلى اليسار
      return Offset(size.width * (1 - f), size.height - 12 - sin(f * pi) * 38);
    }

    final line = Path()..moveTo(pos(-.5).dx, pos(-.5).dy);
    for (var c = -.4; c <= 4.51; c += .1) {
      line.lineTo(pos(c).dx, pos(c).dy);
    }
    canvas.drawPath(
        line,
        Paint()
          ..color = Colors.white.withValues(alpha: .35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(pos(i.toDouble()), 3.5,
          Paint()..color = Colors.white.withValues(alpha: i <= at ? .95 : .6));
    }
    final c = pos(at.clamp(-.42, 4.42));
    canvas.drawCircle(
        c, 20,
        Paint()
          ..shader = RadialGradient(colors: [
            (sun ? kSaffron : Colors.white).withValues(alpha: .55),
            (sun ? kSaffron : Colors.white).withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: c, radius: 20)));
    if (sun) {
      canvas.drawCircle(c, 8.5, Paint()..color = const Color(0xFFF6C467));
    } else {
      // هلال: قوس دائرة نصف قطرها 8.5 يقطعها قوس من دائرة 7.5
      canvas.drawPath(
          Path()
            ..moveTo(c.dx + 1.19, c.dy - 8.42)
            ..arcToPoint(c + const Offset(-7.75, 3.5),
                radius: const Radius.circular(8.5), largeArc: true)
            ..arcToPoint(c + const Offset(1.19, -8.42),
                radius: const Radius.circular(7.5), clockwise: false)
            ..close(),
          Paint()..color = const Color(0xFFF4EBD2));
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.at != at || old.sun != sun;
}

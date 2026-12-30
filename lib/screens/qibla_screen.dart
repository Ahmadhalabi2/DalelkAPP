import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

const _kPrimary    = Color(0xFF1b4332);
const _kPrimaryMid = Color(0xFF2d6a4f);
const _kAccent     = Color(0xFFC5A059);
const _kAccentL    = Color(0xFFE8C87A);

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen>
    with SingleTickerProviderStateMixin {
  double? _qiblaAngle;
  double  _deviceHeading = 0.0;
  String  _locationName  = '';
  bool    _isLoading     = false;
  String  _error         = '';

  late AnimationController _pulseCtrl;
  late Animation<double>   _pulseAnim;

  static const double _kaabatLat = 21.4225;
  static const double _kaabatLng = 39.8262;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _pulseAnim = Tween(begin: 0.95, end: 1.05).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _getQiblaDirection();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  double _calculateQibla(double lat, double lng) {
    final lat1 = lat * pi / 180;
    final lat2 = _kaabatLat * pi / 180;
    final dLng = (_kaabatLng - lng) * pi / 180;
    final x    = sin(dLng) * cos(lat2);
    final y    = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);
    return (atan2(x, y) * 180 / pi + 360) % 360;
  }

  Future<void> _getQiblaDirection() async {
    setState(() { _isLoading = true; _error = ''; });
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() {
          _error = perm == LocationPermission.deniedForever
              ? 'تم رفض إذن الموقع نهائياً. يرجى تفعيله من الإعدادات.'
              : 'لم يُمنح إذن الموقع. يرجى السماح للتطبيق.';
          _isLoading = false;
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      setState(() {
        _qiblaAngle   = _calculateQibla(pos.latitude, pos.longitude);
        _locationName =
            '${pos.latitude.toStringAsFixed(3)}°، ${pos.longitude.toStringAsFixed(3)}°';
        _isLoading    = false;
      });
    } catch (e) {
      setState(() { _error = 'خطأ في تحديد الموقع'; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(isDark),
        drawer: const AppDrawer(),
        bottomNavigationBar: const BottomNavBar(currentIndex: -1),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(children: [
            // ── Hero header ──
            _buildHero(isDark, size),

            const SizedBox(height: 20),

            if (_isLoading)
              _buildLoading(isDark)
            else if (_error.isNotEmpty)
              _buildError(isDark)
            else if (_qiblaAngle != null) ...[
              // compass
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildCompass(isDark),
              ),
              const SizedBox(height: 20),
              // info row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildInfoRow(isDark),
              ),
            ],

            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildTips(isDark),
            ),
            const SizedBox(height: 36),
          ]),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Builder(builder: (ctx) => IconButton(
        icon: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.menu_rounded, color: Colors.white, size: 19),
        ),
        onPressed: () => Scaffold.of(ctx).openDrawer(),
      )),
      title: const Text('اتجاه القبلة',
          style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
              fontWeight: FontWeight.bold, color: Colors.white,
              shadows: [Shadow(color: Colors.black26, blurRadius: 8)])),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton(
            icon: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.refresh_rounded,
                  color: Colors.white, size: 19),
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              _getQiblaDirection();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHero(bool isDark, Size size) {
    return Stack(children: [
      ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        child: Container(
          width: double.infinity,
          height: size.height * 0.22,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF0a2218), _kPrimary]
                  : [_kPrimary, _kPrimaryMid],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
          ),
          child: CustomPaint(painter: _HeroBgPainter()),
        ),
      ),
      SizedBox(
        height: size.height * 0.22,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: _kAccent.withOpacity(0.3), width: 1),
                  ),
                  child: const Text(
                    '﴾ فَوَلِّ وَجْهَكَ شَطْرَ الْمَسْجِدِ الْحَرَامِ ﴿',
                    style: TextStyle(fontFamily: 'Amiri', fontSize: 17,
                        color: _kAccentL, height: 1.8),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _buildLoading(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(children: [
        Container(
          width: 60, height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _kPrimary.withOpacity(0.1),
            border: Border.all(color: _kAccent.withOpacity(0.3), width: 1.5),
          ),
          child: const Center(
            child: CircularProgressIndicator(
                color: _kAccent, strokeWidth: 2.5)),
        ),
        const SizedBox(height: 16),
        Text('جاري تحديد موقعك...',
            style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey[600],
                fontSize: 14)),
      ]),
    );
  }

  Widget _buildError(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(isDark ? 0.1 : 0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.red.withOpacity(0.3), width: 1),
        ),
        child: Column(children: [
          const Icon(Icons.location_off_rounded, color: Colors.red, size: 44),
          const SizedBox(height: 14),
          Text(_error,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.red[400], fontSize: 14, height: 1.6)),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _getQiblaDirection,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('إعادة المحاولة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 12),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildCompass(bool isDark) {
    return StreamBuilder<CompassEvent>(
      stream: FlutterCompass.events,
      builder: (ctx, snap) {
        if (snap.hasData && snap.data!.heading != null) {
          _deviceHeading = snap.data!.heading!;
        }

        if (!snap.hasData && !snap.hasError) {
          return _buildLoading(isDark);
        }

        if (snap.hasError || snap.data?.heading == null) {
          return _buildNoCompassFallback(isDark);
        }

        final needleAngle =
            ((_qiblaAngle! - _deviceHeading) * pi / 180);
        final diff       = ((_qiblaAngle! - _deviceHeading) % 360 + 360) % 360;
        final normalized = diff > 180 ? 360 - diff : diff;

        return Column(children: [
          // ── compass circle ──
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, __) {
              return Transform.scale(
                scale: normalized < 5 ? _pulseAnim.value : 1.0,
                child: SizedBox(
                  width: 300, height: 300,
                  child: Stack(alignment: Alignment.center, children: [
                    // outer ring
                    Container(
                      width: 300, height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
                            ? const Color(0xFF1A1A1A)
                            : Colors.white,
                        border: Border.all(
                          color: normalized < 5
                              ? Colors.green.withOpacity(0.6)
                              : _kAccent.withOpacity(0.3),
                          width: normalized < 5 ? 3 : 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: normalized < 5
                                ? Colors.green.withOpacity(0.2)
                                : _kPrimary.withOpacity(0.12),
                            blurRadius: 30, spreadRadius: 4),
                        ],
                      ),
                    ),

                    // degree marks
                    CustomPaint(
                      painter: _CompassRingPainter(isDark),
                      size: const Size(300, 300),
                    ),

                    // direction labels
                    ..._directionLabels(isDark),

                    // needle
                    Transform.rotate(
                      angle: needleAngle,
                      child: const SizedBox(
                        width: 20, height: 220,
                        child: CustomPaint(painter: _NeedlePainter()),
                      ),
                    ),

                    // kaaba icon at needle tip
                    Transform.rotate(
                      angle: needleAngle,
                      child: Transform.translate(
                        offset: const Offset(0, -100),
                        child: Transform.rotate(
                          angle: -needleAngle,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [_kAccentL, _kAccent],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: _kAccent.withOpacity(0.5),
                                  blurRadius: 12, spreadRadius: 2),
                              ],
                            ),
                            child: const Icon(Icons.mosque_rounded,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ),

                    // center dot
                    Container(
                      width: 16, height: 16,
                      decoration: BoxDecoration(
                        color: _kPrimary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _kPrimary.withOpacity(0.4),
                            blurRadius: 8),
                        ],
                      ),
                    ),
                  ]),
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          // accuracy indicator
          _buildAccuracyIndicator(normalized),
        ]);
      },
    );
  }

  Widget _buildAccuracyIndicator(double normalized) {
    String label; Color color; IconData icon;
    if (normalized < 5) {
      label = 'أنت متجه نحو القبلة ✓';
      color = Colors.green; icon = Icons.check_circle_rounded;
    } else if (normalized < 15) {
      label = 'قريب جداً من القبلة';
      color = Colors.lightGreen; icon = Icons.near_me_rounded;
    } else if (normalized < 45) {
      label = 'دوِّر قليلاً نحو القبلة';
      color = Colors.orange; icon = Icons.rotate_right_rounded;
    } else {
      label = 'أدِر الجهاز نحو الأيقونة الذهبية';
      color = Colors.red; icon = Icons.rotate_right_rounded;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(
            color: color, fontSize: 14, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _buildNoCompassFallback(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.withOpacity(0.3), width: 1),
      ),
      child: Column(children: [
        const Icon(Icons.compass_calibration_rounded,
            color: Colors.orange, size: 44),
        const SizedBox(height: 14),
        const Text('جهازك لا يدعم البوصلة',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.orange,
                fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(
          'زاوية القبلة من الشمال: ${_qiblaAngle!.toStringAsFixed(1)}°',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.grey[300] : Colors.grey[700]),
        ),
      ]),
    );
  }

  List<Widget> _directionLabels(bool isDark) {
    const dirs = [
      ('ش', 0.0), ('ش.ش', 45.0), ('ش', 90.0), ('ج.ش', 135.0),
      ('ج', 180.0), ('ج.غ', 225.0), ('غ', 270.0), ('ش.غ', 315.0),
    ];
    return dirs.map((d) {
      final a = d.$2 * pi / 180;
      const r = 118.0;
      return Positioned(
        left: 150 + r * sin(a) - 11,
        top:  150 - r * cos(a) - 9,
        child: Text(d.$1,
            style: TextStyle(
              fontSize: d.$2 == 0 || d.$2 == 90 || d.$2 == 180 || d.$2 == 270
                  ? 13 : 10,
              fontWeight: d.$2 == 0 || d.$2 == 90 || d.$2 == 180 || d.$2 == 270
                  ? FontWeight.w800 : FontWeight.w500,
              color: isDark ? Colors.grey[300] : Colors.grey[600],
            )),
      );
    }).toList();
  }

  Widget _buildInfoRow(bool isDark) {
    return Row(children: [
      _infoChip(
        icon: Icons.my_location_rounded,
        label: 'موقعك',
        value: _locationName,
        isDark: isDark,
      ),
      const SizedBox(width: 12),
      _infoChip(
        icon: Icons.explore_rounded,
        label: 'القبلة',
        value: '${_qiblaAngle!.toStringAsFixed(1)}°',
        isDark: isDark,
      ),
    ]);
  }

  Widget _infoChip({required IconData icon, required String label,
      required String value, required bool isDark}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
              blurRadius: 12, offset: const Offset(0, 3)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Row(children: [
            Icon(icon, color: _kAccent, size: 15),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.grey[500] : Colors.grey[500])),
          ]),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF1a1a1a))),
        ]),
      ),
    );
  }

  Widget _buildTips(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kPrimary.withOpacity(isDark ? 0.15 : 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kPrimary.withOpacity(0.2), width: 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.info_outline_rounded,
              color: _kAccent, size: 18),
          const SizedBox(width: 8),
          Text('طريقة الاستخدام',
              style: TextStyle(
                fontWeight: FontWeight.w800, fontSize: 14,
                color: isDark ? Colors.white : _kPrimary)),
        ]),
        const SizedBox(height: 12),
        ...[
          'أمسك الجهاز أفقياً موازياً للأرض',
          'أدِر جسمك حتى يصبح المؤشر أخضر',
          'الأيقونة الذهبية تشير دائماً نحو القبلة',
          'إذا كانت البوصلة غير دقيقة — حرّك الجهاز على شكل رقم 8',
        ].map((t) => Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Container(
              width: 5, height: 5,
              margin: const EdgeInsets.only(top: 7, left: 8),
              decoration: const BoxDecoration(
                  color: _kAccent, shape: BoxShape.circle),
            ),
            Expanded(child: Text(t, style: TextStyle(
                fontSize: 13, height: 1.5,
                color: isDark ? Colors.grey[300] : Colors.grey[700]))),
          ]),
        )),
      ]),
    );
  }
}

// ═════════════════════════════════════════════
//  Painters
// ═════════════════════════════════════════════
class _NeedlePainter extends CustomPainter {
  const _NeedlePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // north half (gold → qibla)
    canvas.drawPath(
      Path()
        ..moveTo(cx, cy - size.height * 0.44)
        ..lineTo(cx + 8, cy)
        ..lineTo(cx - 8, cy)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          colors: [_kAccentL, _kAccent],
          begin: Alignment.topCenter, end: Alignment.center,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill,
    );

    // south half (grey)
    canvas.drawPath(
      Path()
        ..moveTo(cx, cy + size.height * 0.33)
        ..lineTo(cx + 6, cy)
        ..lineTo(cx - 6, cy)
        ..close(),
      Paint()..color = const Color(0xFF9E9E9E)..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

class _CompassRingPainter extends CustomPainter {
  final bool isDark;
  const _CompassRingPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r      = size.width / 2 - 4;

    final tickPaint = Paint()
      ..color = isDark ? Colors.grey[700]! : Colors.grey[300]!
      ..strokeWidth = 1;

    final majorPaint = Paint()
      ..color = _kAccent.withOpacity(0.5)
      ..strokeWidth = 1.5;

    for (int i = 0; i < 72; i++) {
      final angle  = i * 5 * pi / 180;
      final isMaj  = i % 9 == 0;
      final tickLen = isMaj ? 10.0 : 5.0;
      final p1 = Offset(center.dx + r * sin(angle),
          center.dy - r * cos(angle));
      final p2 = Offset(
          center.dx + (r - tickLen) * sin(angle),
          center.dy - (r - tickLen) * cos(angle));
      canvas.drawLine(p1, p2, isMaj ? majorPaint : tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CompassRingPainter old) =>
      old.isDark != isDark;
}

class _HeroBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(Offset(size.width, size.height), i * 60.0, p);
    }
    final rp = Paint()..color = Colors.white.withOpacity(0.06);
    final rng = Random(55);
    for (int i = 0; i < 20; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.5 + 0.4, rp);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

// ─────────────────────────────────────────────
//  Constants
// ─────────────────────────────────────────────
const _kBg0    = Color(0xFF03090a);
const _kBg1    = Color(0xFF061511);
const _kBg2    = Color(0xFF0d2a1c);
const _kBg3    = Color(0xFF1b4332);
const _kAccent = Color(0xFFC5A059);
const _kGold1  = Color(0xFFd4a84b);
const _kGold2  = Color(0xFFFFE082);

// ─────────────────────────────────────────────
//  SplashScreen
// ─────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  // ── Controllers ──────────────────────────────
  late AnimationController _bgCtrl;       // star twinkle
  late AnimationController _moonCtrl;     // crescent entrance
  late AnimationController _ringCtrl;     // ripple rings
  late AnimationController _logoCtrl;     // logo pop
  late AnimationController _textCtrl;     // title + tagline
  late AnimationController _loadingCtrl;  // arc spinner
  late AnimationController _shimmerCtrl;  // gold shimmer on title
  late AnimationController _exitCtrl;     // fade-out

  // ── Animations ───────────────────────────────
  late Animation<double> _moonScale;
  late Animation<double> _moonGlow;
  late Animation<double> _logoScale;
  late Animation<double> _logoRotate;
  late Animation<double> _logoGlow;
  late Animation<double> _textFade;
  late Animation<double> _textSlide;
  late Animation<double> _basmalahFade;
  late Animation<double> _basmalahSlide;
  late Animation<double> _shimmerPos;
  late Animation<double> _exitFade;
  late Animation<double> _exitSlide;

  bool   _navigating  = false;
  Timer? _fallbackTimer;

  // ─────────────────────────────────────────────
  //  Init
  // ─────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _setupAnimations();
    _startSequence();
    _initializeApp();
    _fallbackTimer = Timer(const Duration(seconds: 9), () {
      if (mounted && !_navigating) _navigate();
    });
  }

  void _setupAnimations() {
    // ── background star twinkle ──
    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 4))
      ..repeat();

    // ── crescent ──
    _moonCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000));
    _moonScale = CurvedAnimation(parent: _moonCtrl, curve: Curves.elasticOut)
        .drive(Tween(begin: 0.0, end: 1.0));
    _moonGlow  = CurvedAnimation(parent: _moonCtrl, curve: Curves.easeOut)
        .drive(Tween(begin: 0.0, end: 1.0));

    // ── ripple rings ──
    _ringCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600))
      ..repeat();

    // ── logo ──
    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600));
    _logoScale  = CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut)
        .drive(Tween(begin: 0.0, end: 1.0));
    _logoRotate = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutBack)
        .drive(Tween(begin: -0.25, end: 0.0));
    _logoGlow   = CurvedAnimation(parent: _logoCtrl,
            curve: const Interval(0.5, 1.0, curve: Curves.easeOut))
        .drive(Tween(begin: 0.0, end: 1.0));

    // ── text ──
    _textCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _textFade  = CurvedAnimation(parent: _textCtrl, curve: Curves.easeIn)
        .drive(Tween(begin: 0.0, end: 1.0));
    _textSlide = CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic)
        .drive(Tween(begin: 45.0, end: 0.0));
    _basmalahFade = CurvedAnimation(
            parent: _textCtrl,
            curve: const Interval(0.35, 1.0, curve: Curves.easeIn))
        .drive(Tween(begin: 0.0, end: 1.0));
    _basmalahSlide = CurvedAnimation(
            parent: _textCtrl,
            curve: const Interval(0.35, 1.0, curve: Curves.easeOut))
        .drive(Tween(begin: -35.0, end: 0.0));

    // ── gold shimmer ──
    _shimmerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat();
    _shimmerPos = CurvedAnimation(parent: _shimmerCtrl, curve: Curves.easeInOut)
        .drive(Tween(begin: -1.5, end: 2.5));

    // ── arc spinner ──
    _loadingCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat();

    // ── exit ──
    _exitCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 480));
    final exitCurve =
        CurvedAnimation(parent: _exitCtrl, curve: Curves.easeInCubic);
    _exitFade  = exitCurve.drive(Tween(begin: 1.0, end: 0.0));
    _exitSlide = exitCurve.drive(Tween(begin: 0.0, end: -24.0));
  }

  void _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;
    _moonCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    _logoCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 850));
    if (!mounted) return;
    _textCtrl.forward();
  }

  Future<void> _initializeApp() async {
    final minTime = Future.delayed(const Duration(seconds: 5));
    try {
      final connectivity = await Connectivity().checkConnectivity();
      final isOffline = connectivity == ConnectivityResult.none;
      if (!isOffline) {
        await Firebase.initializeApp()
            .timeout(const Duration(seconds: 4));
      }
      final prefs = await SharedPreferences.getInstance();
      final isFirst = prefs.getBool('is_first_launch') ?? true;
      if (isFirst) await prefs.setBool('is_first_launch', false);
    } catch (e) {
      debugPrint('Splash init error: $e');
    }
    await minTime;
    if (mounted) _navigate();
  }

  Future<void> _navigate() async {
    if (_navigating || !mounted) return;
    _navigating = true;
    _fallbackTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await _exitCtrl.forward();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity:
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _bgCtrl.dispose();
    _moonCtrl.dispose();
    _ringCtrl.dispose();
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _shimmerCtrl.dispose();
    _loadingCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _kBg0,
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _bgCtrl, _moonCtrl, _ringCtrl,
          _logoCtrl, _textCtrl, _shimmerCtrl,
          _loadingCtrl, _exitCtrl,
        ]),
        builder: (context, _) {
          return FadeTransition(
            opacity: _exitFade,
            child: Transform.translate(
              offset: Offset(0, _exitSlide.value),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1 ── Deep gradient background
                  _buildBackground(),

                  // 2 ── Starfield
                  CustomPaint(
                    painter: _StarfieldPainter(_bgCtrl.value),
                    size: Size.infinite,
                  ),

                  // 3 ── Nebula glow (static)
                  _buildNebula(size),

                  // 4 ── Ripple rings
                  Center(
                    child: CustomPaint(
                      painter: _RipplePainter(_ringCtrl.value),
                      size: Size(size.width * 0.95, size.width * 0.95),
                    ),
                  ),

                  // 5 ── Crescent moon
                  Positioned(
                    top: size.height * 0.07,
                    right: size.width * 0.07,
                    child: Transform.scale(
                      scale: _moonScale.value,
                      child: _buildCrescentMoon(_moonGlow.value),
                    ),
                  ),

                  // 6 ── Small decorative stars (corner)
                  _buildConstellationDots(size),

                  // 7 ── Main content
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Bismillah (slides down from top)
                        Transform.translate(
                          offset: Offset(0, _basmalahSlide.value),
                          child: Opacity(
                            opacity: _basmalahFade.value.clamp(0.0, 1.0),
                            child: _buildBasmalah(),
                          ),
                        ),

                        const SizedBox(height: 36),

                        // Logo
                        Transform.scale(
                          scale: _logoScale.value,
                          child: Transform.rotate(
                            angle: _logoRotate.value,
                            child: _buildLogo(_logoGlow.value),
                          ),
                        ),

                        const SizedBox(height: 40),

                        // Title + tagline (slides up)
                        Transform.translate(
                          offset: Offset(0, _textSlide.value),
                          child: Opacity(
                            opacity: _textFade.value.clamp(0.0, 1.0),
                            child: _buildTitleSection(),
                          ),
                        ),

                        const SizedBox(height: 64),

                        // Loader
                        Opacity(
                          opacity: _textFade.value.clamp(0.0, 1.0),
                          child: _buildLoader(),
                        ),
                      ],
                    ),
                  ),

                  // 8 ── Bottom arch decoration
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Opacity(
                      opacity: _textFade.value.clamp(0.0, 1.0),
                      child: _buildBottomDecor(size),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Widgets
  // ─────────────────────────────────────────────
  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.0, 0.1),
          radius: 1.4,
          colors: [_kBg2, _kBg1, _kBg0],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
    );
  }

  Widget _buildNebula(Size size) {
    return Positioned(
      top: size.height * 0.15,
      left: -size.width * 0.3,
      child: Container(
        width: size.width * 0.9,
        height: size.width * 0.9,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              _kBg3.withOpacity(0.18),
              _kBg3.withOpacity(0.06),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConstellationDots(Size size) {
    return Positioned(
      top: size.height * 0.03,
      left: size.width * 0.05,
      child: SizedBox(
        width: size.width * 0.5,
        height: size.height * 0.25,
        child: CustomPaint(
          painter: _ConstellationPainter(),
        ),
      ),
    );
  }

  Widget _buildCrescentMoon(double glow) {
    return SizedBox(
      width: 100,
      height: 100,
      child: CustomPaint(
        painter: _CrescentPainter(glow),
      ),
    );
  }

  Widget _buildBasmalah() {
    return Column(
      children: [
        // decorative line
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _goldLine(50),
            Container(
              width: 5, height: 5,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _kAccent.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
            ),
            _goldLine(50),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 20,
            color: _kAccent,
            height: 1.9,
            letterSpacing: 1,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _goldLine(50),
            Container(
              width: 5, height: 5,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _kAccent.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
            ),
            _goldLine(50),
          ],
        ),
      ],
    );
  }

  Widget _goldLine(double w) => Container(
        width: w,
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.transparent, _kAccent.withOpacity(0.5), Colors.transparent],
          ),
        ),
      );

  Widget _buildLogo(double glow) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // outer glow halo
        AnimatedContainer(
          duration: Duration.zero,
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                _kAccent.withOpacity(0.18 * glow),
                _kAccent.withOpacity(0.06 * glow),
                Colors.transparent,
              ],
            ),
          ),
        ),

        // ring 1
        Container(
          width: 158,
          height: 158,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: _kAccent.withOpacity(0.18),
              width: 1,
            ),
          ),
        ),

        // ring 2 (dashed effect via CustomPaint)
        SizedBox(
          width: 174,
          height: 174,
          child: CustomPaint(painter: _DashedRingPainter()),
        ),

        // main circle
        Container(
          width: 138,
          height: 138,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [_kBg2, _kBg1, _kBg0],
              stops: [0.0, 0.6, 1.0],
            ),
            border: Border.all(
              color: _kAccent.withOpacity(0.55),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: _kAccent.withOpacity(0.28 * glow),
                blurRadius: 50,
                spreadRadius: 6,
              ),
              BoxShadow(
                color: _kBg3.withOpacity(0.6),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // mosque icon
              const Icon(
                Icons.mosque_rounded,
                size: 68,
                color: _kAccent,
              ),
              // shimmer overlay clipped to icon area
              ClipOval(
                child: SizedBox(
                  width: 138,
                  height: 138,
                  child: CustomPaint(
                    painter: _ShimmerPainter(_shimmerPos.value),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTitleSection() {
    return Column(
      children: [
        // app name with gold shimmer shader
        ShaderMask(
          shaderCallback: (bounds) {
            final pos = _shimmerPos.value;
            return LinearGradient(
              begin: Alignment(pos - 1, 0),
              end: Alignment(pos + 1, 0),
              colors: const [_kGold1, _kGold2, _kGold2, _kGold1],
              stops: const [0.0, 0.45, 0.55, 1.0],
            ).createShader(bounds);
          },
          child: const Text(
            'دليلك',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 76,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 6,
              height: 1,
              shadows: [
                Shadow(color: _kAccent, blurRadius: 30),
                Shadow(color: _kAccent, blurRadius: 60),
              ],
            ),
          ),
        ),

        const SizedBox(height: 18),

        // ornament divider
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _goldLine(44),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 4, height: 4,
                      decoration: const BoxDecoration(
                          color: _kAccent, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Container(width: 6, height: 6,
                      decoration: const BoxDecoration(
                          color: _kAccent, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Container(width: 4, height: 4,
                      decoration: const BoxDecoration(
                          color: _kAccent, shape: BoxShape.circle)),
                ],
              ),
            ),
            _goldLine(44),
          ],
        ),

        const SizedBox(height: 16),

        // tagline pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _kAccent.withOpacity(0.1),
                _kBg3.withOpacity(0.2),
                _kAccent.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _kAccent.withOpacity(0.22), width: 1),
          ),
          child: const Text(
            'تطبيقك الإسلامي الشامل',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              color: Colors.white60,
              letterSpacing: 2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoader() {
    return Column(
      children: [
        SizedBox(
          width: 52,
          height: 52,
          child: CustomPaint(
            painter: _ArcLoaderPainter(_loadingCtrl.value),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'جاري التحميل...',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12,
            color: Colors.white.withOpacity(0.35),
            letterSpacing: 2.5,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomDecor(Size size) {
    return SizedBox(
      height: 110,
      child: CustomPaint(
        painter: _BottomArchPainter(),
        size: Size(size.width, 110),
      ),
    );
  }
}

// ═════════════════════════════════════════════
//  PAINTERS
// ═════════════════════════════════════════════

/// Twinkling starfield — density & size improved
class _StarfieldPainter extends CustomPainter {
  final double t;
  _StarfieldPainter(this.t);

  static final _stars = List.generate(80, (i) {
    final rnd = Random(i * 13 + 7);
    return (
      x:     rnd.nextDouble(),
      y:     rnd.nextDouble(),
      r:     rnd.nextDouble() * 2.4 + 0.3,
      phase: rnd.nextDouble(),
      gold:  rnd.nextDouble() > 0.82,  // 18% gold stars
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in _stars) {
      final blink = (sin((t + s.phase) * 2 * pi) * 0.5 + 0.5);
      final baseColor = s.gold
          ? Color.lerp(
              _kAccent.withOpacity(0.1),
              _kAccent.withOpacity(0.75),
              blink)!
          : Color.lerp(
              Colors.white.withOpacity(0.05),
              Colors.white.withOpacity(0.65),
              blink)!;

      // draw glow for bigger stars
      if (s.r > 1.5) {
        canvas.drawCircle(
          Offset(s.x * size.width, s.y * size.height),
          s.r * 2.5,
          Paint()
            ..color = baseColor.withOpacity(baseColor.opacity * 0.3)
            ..maskFilter =
                const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
      canvas.drawCircle(
        Offset(s.x * size.width, s.y * size.height),
        s.r,
        Paint()..color = baseColor,
      );
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) => old.t != t;
}

/// Expanding ripple rings from center
class _RipplePainter extends CustomPainter {
  final double t;
  _RipplePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR   = size.width / 2;

    for (int i = 0; i < 5; i++) {
      final progress = ((t + i * 0.2) % 1.0);
      final radius   = progress * maxR;
      final opacity  = (1.0 - progress) * 0.14;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = _kAccent.withOpacity(opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}

/// Golden crescent moon with richer glow
class _CrescentPainter extends CustomPainter {
  final double glow;
  _CrescentPainter(this.glow);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2;

    // outer glow
    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.88,
      Paint()
        ..color = _kAccent.withOpacity(glow * 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );

    // inner glow
    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.6,
      Paint()
        ..color = _kGold2.withOpacity(glow * 0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // crescent shape
    final moonPath = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(cx, cy), radius: r * 0.74));
    final cutPath = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(cx - r * 0.28, cy - r * 0.06),
          radius: r * 0.63));
    final crescent =
        Path.combine(PathOperation.difference, moonPath, cutPath);

    // fill
    canvas.drawPath(
      crescent,
      Paint()
        ..shader = LinearGradient(
          colors: [
            _kGold2.withOpacity(0.9 * glow),
            _kAccent.withOpacity(0.8 * glow),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r))
        ..style = PaintingStyle.fill,
    );

    // rim highlight
    canvas.drawPath(
      crescent,
      Paint()
        ..color = Colors.white.withOpacity(0.3 * glow)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // small star near moon
    final starX = cx + r * 0.55;
    final starY = cy - r * 0.52;
    canvas.drawCircle(
      Offset(starX, starY),
      2.5,
      Paint()
        ..color = Colors.white.withOpacity(0.7 * glow)
        ..maskFilter =
            const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(
      Offset(starX, starY),
      1.4,
      Paint()..color = Colors.white.withOpacity(0.9 * glow),
    );
  }

  @override
  bool shouldRepaint(_CrescentPainter old) => old.glow != glow;
}

/// Dashed outer ring around logo
class _DashedRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 1;
    const dashCount = 36;
    const dashLen   = 0.08;
    final paint = Paint()
      ..color = _kAccent.withOpacity(0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < dashCount; i++) {
      final startAngle = (i / dashCount) * 2 * pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        dashLen,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

/// Shimmer sweep over logo circle
class _ShimmerPainter extends CustomPainter {
  final double pos;
  _ShimmerPainter(this.pos);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(pos - 0.6, -1),
          end:   Alignment(pos + 0.6, 1),
          colors: [
            Colors.transparent,
            Colors.white.withOpacity(0.07),
            Colors.white.withOpacity(0.12),
            Colors.white.withOpacity(0.07),
            Colors.transparent,
          ],
          stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
  }

  @override
  bool shouldRepaint(_ShimmerPainter old) => old.pos != pos;
}

/// Small constellation dot pattern (top-left)
class _ConstellationPainter extends CustomPainter {
  static final _pts = List.generate(12, (i) {
    final rnd = Random(i * 31 + 5);
    return Offset(rnd.nextDouble(), rnd.nextDouble());
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _kAccent.withOpacity(0.35)
      ..strokeWidth = 0.6;

    final dotPaint = Paint()..color = _kAccent.withOpacity(0.5);

    // connect nearby points
    for (int i = 0; i < _pts.length; i++) {
      for (int j = i + 1; j < _pts.length; j++) {
        final a = Offset(_pts[i].dx * size.width,  _pts[i].dy * size.height);
        final b = Offset(_pts[j].dx * size.width,  _pts[j].dy * size.height);
        if ((a - b).distance < size.width * 0.35) {
          canvas.drawLine(a, b, paint);
        }
      }
      canvas.drawCircle(
        Offset(_pts[i].dx * size.width, _pts[i].dy * size.height),
        1.6,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

/// Arc spinner with glowing dot at tip
class _ArcLoaderPainter extends CustomPainter {
  final double t;
  _ArcLoaderPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // track
    canvas.drawCircle(
        center, radius,
        Paint()
          ..color = Colors.white.withOpacity(0.07)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);

    // arc
    final startAngle = t * 2 * pi - pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      pi * 1.5,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle:   startAngle + pi * 1.5,
          colors: const [_kGold1, _kGold2, _kGold1],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // glowing tip dot
    final dotAngle = startAngle + pi * 1.5;
    final dotX = center.dx + radius * cos(dotAngle);
    final dotY = center.dy + radius * sin(dotAngle);
    canvas.drawCircle(Offset(dotX, dotY), 5,
        Paint()
          ..color = _kGold2.withOpacity(0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawCircle(Offset(dotX, dotY), 2.8,
        Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ArcLoaderPainter old) => old.t != t;
}

/// Bottom arch with gold edge line
class _BottomArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end:   Alignment.bottomCenter,
        colors: [Colors.transparent, _kAccent.withOpacity(0.055)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path()
      ..moveTo(0, size.height * 0.55)
      ..quadraticBezierTo(
          size.width / 2, 0, size.width, size.height * 0.55)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, fill);

    // gold arch line
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.1, size.height * 0.52)
        ..quadraticBezierTo(
            size.width / 2, size.height * 0.03,
            size.width * 0.9, size.height * 0.52),
      Paint()
        ..color = _kAccent.withOpacity(0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

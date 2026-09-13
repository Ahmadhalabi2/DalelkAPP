import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  // ===== Controllers =====
  late AnimationController _bgCtrl;       // نجوم الخلفية
  late AnimationController _moonCtrl;     // القمر الهلالي
  late AnimationController _ringCtrl;     // الحلقات المتموجة
  late AnimationController _logoCtrl;     // اللوجو المركزي
  late AnimationController _textCtrl;     // النص
  late AnimationController _loadingCtrl;  // مؤشر التحميل
  late AnimationController _exitCtrl;     // انتقال الخروج

  // ===== Animations =====
  late Animation<double> _moonScale;
  late Animation<double> _moonGlow;
  late Animation<double> _logoScale;
  late Animation<double> _logoRotate;
  late Animation<double> _textFade;
  late Animation<double> _textSlide;
  late Animation<double> _basmalahFade;
  late Animation<double> _basmalahSlide;
  late Animation<double> _exitFade;
  late Animation<double> _exitSlide;

  String _loadingStatus = '';
  bool _navigating = false;
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startSequence();
    _initializeApp();

    // Timer قابل للإلغاء — يُلغى تلقائياً عند اكتمال التهيئة
    _fallbackTimer = Timer(const Duration(seconds: 8), () {
      if (mounted && !_navigating) _navigate();
    });
  }

  void _setupAnimations() {
    // --- خلفية النجوم (تتكرر باستمرار) ---
    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 4))
      ..repeat();

    // --- القمر يظهر ببطء ويكبر ---
    _moonCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800));
    _moonScale = CurvedAnimation(parent: _moonCtrl, curve: Curves.elasticOut)
        .drive(Tween(begin: 0.0, end: 1.0));
    _moonGlow = CurvedAnimation(parent: _moonCtrl, curve: Curves.easeOut)
        .drive(Tween(begin: 0.0, end: 1.0));

    // --- حلقات متموجة (تتكرر) ---
    _ringCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat();

    // --- اللوجو ---
    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _logoScale = CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut)
        .drive(Tween(begin: 0.0, end: 1.0));
    _logoRotate = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutBack)
        .drive(Tween(begin: -0.3, end: 0.0));

    // --- النص ---
    _textCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _textFade = CurvedAnimation(parent: _textCtrl, curve: Curves.easeIn)
        .drive(Tween(begin: 0.0, end: 1.0));
    _textSlide = CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut)
        .drive(Tween(begin: 40.0, end: 0.0));
    _basmalahFade = CurvedAnimation(
            parent: _textCtrl,
            curve: const Interval(0.4, 1.0, curve: Curves.easeIn))
        .drive(Tween(begin: 0.0, end: 1.0));
    _basmalahSlide = CurvedAnimation(
            parent: _textCtrl,
            curve: const Interval(0.4, 1.0, curve: Curves.easeOut))
        .drive(Tween(begin: -30.0, end: 0.0));

    // --- loading ---
    _loadingCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();

    // --- خروج ناعم: تلاشي مع حركة بسيطة للأعلى ---
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    final exitCurve = CurvedAnimation(
      parent: _exitCtrl,
      curve: Curves.easeOutCubic,
    );

    _exitFade = exitCurve.drive(
      Tween<double>(
        begin: 1.0,
        end: 0.0,
      ),
    );

    _exitSlide = exitCurve.drive(
      Tween<double>(
        begin: 0.0,
        end: -18.0,
      ),
    );
  }

  void _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    _moonCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    _logoCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _textCtrl.forward();
  }

  Future<void> _initializeApp() async {
    // نضمن مدة أنيميشن لا أقل من 2.5 ثانية وأقصاها 5 ثواني
    final minTime = Future.delayed(const Duration(seconds: 5));

    try {
      final connectivity = await Connectivity().checkConnectivity();
      final isOffline = connectivity == ConnectivityResult.none;

      if (!isOffline) {
        try {
          await Firebase.initializeApp()
              .timeout(const Duration(seconds: 4));
        } catch (e) {
          debugPrint('Firebase init failed: $e');
        }
      }

      try {
        final prefs = await SharedPreferences.getInstance();
        final isFirst = prefs.getBool('is_first_launch') ?? true;
        if (isFirst) await prefs.setBool('is_first_launch', false);
      } catch (_) {}

    } catch (e) {
      debugPrint('Splash init error: $e');
    }

    // انتظر حتى تنتهي المدة الدنيا (2.5 ث) قبل الانتقال
    await minTime;
    if (mounted) _navigate();
  }

  Future<void> _navigate() async {
    if (_navigating || !mounted) return;
    _navigating = true;
    _fallbackTimer?.cancel(); // إلغاء المؤقت فور الانتقال

    await _exitCtrl.forward();
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 360),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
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
    _loadingCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _bgCtrl, _moonCtrl, _ringCtrl,
          _logoCtrl, _textCtrl, _loadingCtrl, _exitCtrl,
        ]),
        builder: (context, _) {
          return FadeTransition(
            opacity: _exitFade,
            child: Transform.translate(
              offset: Offset(0, _exitSlide.value),
              child: Stack(
                fit: StackFit.expand,
                children: [
                // ===== 1. خلفية تدرج عميق =====
                _buildBackground(),

                // ===== 2. نجوم متحركة =====
                CustomPaint(
                  painter: _StarfieldPainter(_bgCtrl.value),
                  size: Size.infinite,
                ),

                // ===== 3. حلقات موجية من المركز =====
                Center(
                  child: CustomPaint(
                    painter: _RipplePainter(_ringCtrl.value),
                    size: Size(size.width * 0.9, size.width * 0.9),
                  ),
                ),

                // ===== 4. قمر هلالي علوي =====
                Positioned(
                  top: size.height * 0.08,
                  right: size.width * 0.08,
                  child: Transform.scale(
                    scale: _moonScale.value,
                    child: _buildCrescentMoon(_moonGlow.value),
                  ),
                ),

                // ===== 5. المحتوى الرئيسي =====
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // البسملة (تنزل من الأعلى)
                      Transform.translate(
                        offset: Offset(0, _basmalahSlide.value),
                        child: Opacity(
                          opacity: _basmalahFade.value,
                          child: _buildBasmalah(),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // اللوجو
                      Transform.scale(
                        scale: _logoScale.value,
                        child: Transform.rotate(
                          angle: _logoRotate.value,
                          child: _buildLogo(),
                        ),
                      ),

                      const SizedBox(height: 36),

                      // العنوان والوصف (يصعد من الأسفل)
                      Transform.translate(
                        offset: Offset(0, _textSlide.value),
                        child: Opacity(
                          opacity: _textFade.value,
                          child: _buildTitleSection(),
                        ),
                      ),

                      const SizedBox(height: 60),

                      // مؤشر التحميل
                      Opacity(
                        opacity: _textFade.value,
                        child: _buildLoader(),
                      ),
                    ],
                  ),
                ),

                // ===== 6. زخرفة سفلية =====
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Opacity(
                    opacity: _textFade.value,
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

  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF060d0a),
            Color(0xFF0d2018),
            Color(0xFF1b4332),
            Color(0xFF0d2018),
            Color(0xFF060d0a),
          ],
          stops: [0.0, 0.25, 0.5, 0.75, 1.0],
        ),
      ),
    );
  }

  Widget _buildCrescentMoon(double glow) {
    return SizedBox(
      width: 90,
      height: 90,
      child: CustomPaint(
        painter: _CrescentPainter(glow),
      ),
    );
  }

  Widget _buildBasmalah() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
              color: const Color(0xFFC5A059).withOpacity(0.4), width: 1),
          top: BorderSide(
              color: const Color(0xFFC5A059).withOpacity(0.4), width: 1),
        ),
      ),
      child: const Text(
        'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
        style: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 18,
          color: Color(0xFFC5A059),
          height: 1.8,
          letterSpacing: 1,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildLogo() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // هالة خارجية
        Container(
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFFC5A059).withOpacity(0.25),
                const Color(0xFFC5A059).withOpacity(0.05),
                Colors.transparent,
              ],
            ),
          ),
        ),
        // الحلقة الوسطى
        Container(
          width: 148,
          height: 148,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFC5A059).withOpacity(0.25),
              width: 1.5,
            ),
          ),
        ),
        // الدائرة الرئيسية
        Container(
          width: 128,
          height: 128,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xFF2d6a4f), Color(0xFF1b4332), Color(0xFF0d2018)],
            ),
            border: Border.all(
              color: const Color(0xFFC5A059).withOpacity(0.6),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFC5A059).withOpacity(0.35),
                blurRadius: 40,
                spreadRadius: 8,
              ),
              BoxShadow(
                color: const Color(0xFF1b4332).withOpacity(0.8),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.mosque_rounded,
              size: 64,
              color: Color(0xFFC5A059),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTitleSection() {
    return Column(
      children: [
        // اسم التطبيق
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Color(0xFFd4a84b),
              Color(0xFFF0C060),
              Color(0xFFd4a84b),
            ],
          ).createShader(bounds),
          child: const Text(
            'دليلك',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 70,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 6,
              height: 1,
              shadows: [
                Shadow(color: Color(0xFFC5A059), blurRadius: 25),
                Shadow(color: Color(0xFFC5A059), blurRadius: 50),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // الخط الفاصل
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent,
                  const Color(0xFFC5A059).withOpacity(0.7),
                ]),
              ),
            ),
            Container(
              width: 6, height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                color: Color(0xFFC5A059),
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 40, height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  const Color(0xFFC5A059).withOpacity(0.7),
                  Colors.transparent,
                ]),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // الوصف
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFFC5A059).withOpacity(0.12),
                const Color(0xFF1b4332).withOpacity(0.2),
                const Color(0xFFC5A059).withOpacity(0.12),
              ],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: const Color(0xFFC5A059).withOpacity(0.25),
            ),
          ),
          child: const Text(
            'تطبيقك الإسلامي الشامل',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 17,
              color: Colors.white70,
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
          width: 48,
          height: 48,
          child: CustomPaint(
            painter: _ArcLoaderPainter(_loadingCtrl.value),
          ),
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: Text(
            _loadingStatus.isEmpty ? 'جاري التحميل...' : _loadingStatus,
            key: ValueKey(_loadingStatus),
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: Colors.white.withOpacity(0.45),
              letterSpacing: 2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomDecor(Size size) {
    return SizedBox(
      height: 100,
      child: CustomPaint(
        painter: _BottomArchPainter(),
        size: Size(size.width, 100),
      ),
    );
  }
}

// ================================================================
// ===== Painters ====
// ================================================================

/// نجوم متحركة تتلألأ
class _StarfieldPainter extends CustomPainter {
  final double t;
  _StarfieldPainter(this.t);

  static final _stars = List.generate(55, (i) {
    final rnd = Random(i * 7 + 3);
    return (
      x: rnd.nextDouble(),
      y: rnd.nextDouble(),
      r: rnd.nextDouble() * 2.2 + 0.4,
      phase: rnd.nextDouble(),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in _stars) {
      final blink = (sin((t + s.phase) * 2 * pi) * 0.5 + 0.5);
      final paint = Paint()
        ..color = Color.lerp(
          const Color(0xFFC5A059).withOpacity(0.15),
          const Color(0xFFFFFFFF).withOpacity(0.7),
          blink,
        )!
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
          Offset(s.x * size.width, s.y * size.height), s.r, paint);
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) => old.t != t;
}

/// حلقات موجية تتمدد من المركز
class _RipplePainter extends CustomPainter {
  final double t;
  _RipplePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;

    for (int i = 0; i < 4; i++) {
      final progress = ((t + i * 0.25) % 1.0);
      final radius = progress * maxR;
      final opacity = (1.0 - progress) * 0.18;
      final paint = Paint()
        ..color = const Color(0xFFC5A059).withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}

/// قمر هلالي ذهبي مع هالة ضوء
class _CrescentPainter extends CustomPainter {
  final double glow;
  _CrescentPainter(this.glow);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;

    // هالة خارجية
    final glowPaint = Paint()
      ..color = const Color(0xFFC5A059).withOpacity(glow * 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(Offset(cx, cy), r * 0.9, glowPaint);

    // القمر الكامل
    final moonPath = Path()..addOval(Rect.fromCircle(
        center: Offset(cx, cy), radius: r * 0.72));

    // الدائرة المقطوعة (تعطي شكل الهلال)
    final cutPath = Path()..addOval(Rect.fromCircle(
        center: Offset(cx - r * 0.26, cy - r * 0.06), radius: r * 0.62));

    final crescentPath =
        Path.combine(PathOperation.difference, moonPath, cutPath);

    final paint = Paint()
      ..color = const Color(0xFFC5A059).withOpacity(0.85 * glow)
      ..style = PaintingStyle.fill;
    canvas.drawPath(crescentPath, paint);

    // بريق على حافة القمر
    final shimmerPaint = Paint()
      ..color = Colors.white.withOpacity(0.35 * glow)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(crescentPath, shimmerPaint);
  }

  @override
  bool shouldRepaint(_CrescentPainter old) => old.glow != glow;
}

/// مؤشر تحميل دائري بذيل ذهبي
class _ArcLoaderPainter extends CustomPainter {
  final double t;
  _ArcLoaderPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // الدائرة الخلفية
    canvas.drawCircle(
        center, radius,
        Paint()
          ..color = Colors.white.withOpacity(0.08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);

    // القوس المتحرك
    final startAngle = t * 2 * pi - pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      pi * 1.4,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + pi * 1.4,
          colors: const [
            Color(0xFFC5A059),
            Color(0xFFFFE082),
            Color(0xFFC5A059),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // نقطة متوهجة عند رأس القوس
    final dotAngle = startAngle + pi * 1.4;
    final dotX = center.dx + radius * cos(dotAngle);
    final dotY = center.dy + radius * sin(dotAngle);
    canvas.drawCircle(
        Offset(dotX, dotY), 4,
        Paint()
          ..color = const Color(0xFFFFE082)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawCircle(
        Offset(dotX, dotY), 2.5,
        Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ArcLoaderPainter old) => old.t != t;
}

/// قوس زخرفي في الأسفل
class _BottomArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          const Color(0xFFC5A059).withOpacity(0.06),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path()
      ..moveTo(0, size.height * 0.6)
      ..quadraticBezierTo(
          size.width / 2, 0, size.width, size.height * 0.6)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);

    // خط ذهبي رفيع
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.15, size.height * 0.58)
        ..quadraticBezierTo(
            size.width / 2, size.height * 0.05,
            size.width * 0.85, size.height * 0.58),
      Paint()
        ..color = const Color(0xFFC5A059).withOpacity(0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

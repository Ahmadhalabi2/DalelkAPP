import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  // زاوية القبلة الجغرافية من الشمال (ثابتة بعد تحديد الموقع)
  double? _qiblaAngle;
  // اتجاه الجهاز الحالي من الـ compass (يتغير باستمرار)
  double _deviceHeading = 0.0;
  String _locationName = '';
  bool _isLoading = false;
  String _error = '';
  bool _compassAvailable = false;

  static const double _kaabatLat = 21.4225;
  static const double _kaabatLng = 39.8262;

  @override
  void initState() {
    super.initState();
    _checkCompassAndLoad();
  }

  Future<void> _checkCompassAndLoad() async {
    // التحقق من توفر البوصلة في الجهاز
    final hasCompass = await FlutterCompass.events != null;
    setState(() => _compassAvailable = hasCompass);
    await _getQiblaDirection();
  }

  /// حساب زاوية القبلة من موقع المستخدم باستخدام معادلة Bearing
  double _calculateQibla(double lat, double lng) {
    final lat1 = lat * pi / 180;
    final lat2 = _kaabatLat * pi / 180;
    final dLng = (_kaabatLng - lng) * pi / 180;
    final x = sin(dLng) * cos(lat2);
    final y = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);
    return (atan2(x, y) * 180 / pi + 360) % 360;
  }

  Future<void> _getQiblaDirection() async {
    setState(() { _isLoading = true; _error = ''; });

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _error = permission == LocationPermission.deniedForever
              ? 'تم رفض إذن الموقع نهائياً. يرجى تفعيله من إعدادات الجهاز.'
              : 'لم يُمنح إذن الموقع. يرجى السماح للتطبيق بالوصول إلى موقعك.';
          _isLoading = false;
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      setState(() {
        _qiblaAngle = _calculateQibla(position.latitude, position.longitude);
        _locationName =
            '${position.latitude.toStringAsFixed(4)}° ، ${position.longitude.toStringAsFixed(4)}°';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'خطأ في تحديد الموقع: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF9F7F2),
      appBar: AppBar(
        title: const Text('اتجاه القبلة',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: const Color(0xFF1b4332),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
              height: 1,
              color: isDark ? Colors.grey[800] : Colors.grey[300]),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _getQiblaDirection,
            tooltip: 'تحديث الموقع',
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ===== Header =====
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF1b4332), Color(0xFF2d6a4f)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(children: [
                Text(
                  '﴾ فَوَلِّ وَجْهَكَ شَطْرَ الْمَسْجِدِ الْحَرَامِ ﴿',
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 17,
                      color: Color(0xFFC5A059), height: 1.8),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 4),
                Text('سورة البقرة - آية 144',
                    style: TextStyle(color: Colors.white60, fontSize: 12)),
              ]),
            ),

            const SizedBox(height: 30),

            if (_isLoading)
              Column(children: [
                const SizedBox(height: 40),
                const CircularProgressIndicator(color: Color(0xFF1b4332)),
                const SizedBox(height: 16),
                Text('جاري تحديد موقعك...',
                    style: TextStyle(
                        color: isDark ? Colors.grey[300] : Colors.grey[700])),
              ])
            else if (_error.isNotEmpty)
              _buildError()
            else if (_qiblaAngle != null)
              _buildCompassWidget(isDark),

            if (_qiblaAngle != null && !_isLoading) ...[
              const SizedBox(height: 24),
              _buildInfoCard(isDark),
            ],

            const SizedBox(height: 24),
            _buildInstructions(isDark),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: -1),
    );
  }

  Widget _buildCompassWidget(bool isDark) {
    return StreamBuilder<CompassEvent>(
      stream: FlutterCompass.events,
      builder: (context, snapshot) {
        // تحديث اتجاه الجهاز من الـ stream
        if (snapshot.hasData && snapshot.data!.heading != null) {
          _deviceHeading = snapshot.data!.heading!;
        }

        // إذا ما في بيانات ولا خطأ → جاري التحميل
        if (!snapshot.hasData && !snapshot.hasError) {
          return const Column(children: [
            CircularProgressIndicator(color: Color(0xFF1b4332)),
            SizedBox(height: 12),
            Text('جاري تشغيل البوصلة...'),
          ]);
        }

        // خطأ من البوصلة (الجهاز لا يدعمها)
        if (snapshot.hasError || snapshot.data?.heading == null) {
          return _buildNoCompassFallback(isDark);
        }

        // زاوية دوران الإبرة = زاوية القبلة - اتجاه الجهاز
        // عندما يكون الناتج = 0 الجهاز يتجه نحو القبلة مباشرة
        final double needleAngle =
            ((_qiblaAngle! - _deviceHeading) * pi / 180);

        return Column(children: [
          // ===== البوصلة =====
          SizedBox(
            width: 300,
            height: 300,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // الحلقة الخارجية
                Container(
                  width: 300, height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                    border: Border.all(
                        color: const Color(0xFFC5A059).withOpacity(0.4),
                        width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF1b4332).withOpacity(0.15),
                          blurRadius: 30, spreadRadius: 5),
                    ],
                  ),
                ),

                // علامات الاتجاهات (ثابتة مع الشاشة)
                ..._buildDirectionLabels(isDark),

                // الإبرة (تدور بناءً على البوصلة + القبلة)
                Transform.rotate(
                  angle: needleAngle,
                  child: CustomPaint(
                    size: const Size(20, 200),
                    painter: _NeedlePainter(),
                  ),
                ),

                // نقطة المركز
                Container(
                  width: 18, height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1b4332),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF1b4332).withOpacity(0.4),
                          blurRadius: 6),
                    ],
                  ),
                ),

                // أيقونة الكعبة فوق الإبرة
                Transform.translate(
                  offset: const Offset(0, -124),
                  child: Transform.rotate(
                    angle: needleAngle,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC5A059),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: const Color(0xFFC5A059).withOpacity(0.4),
                              blurRadius: 8),
                        ],
                      ),
                      child: const Icon(Icons.mosque_rounded,
                          color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ===== الزاوية ومؤشر التوجيه =====
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                  color: const Color(0xFF1b4332),
                  borderRadius: BorderRadius.circular(16)),
              child: Text(
                'القبلة: ${_qiblaAngle!.toStringAsFixed(1)}°',
                style: const TextStyle(color: Colors.white,
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2A2A2A) : Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'الجهاز: ${_deviceHeading.toStringAsFixed(1)}°',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87),
              ),
            ),
          ]),

          const SizedBox(height: 14),

          // ===== مؤشر الدقة =====
          _buildAccuracyIndicator(_deviceHeading, isDark),
        ]);
      },
    );
  }

  /// مؤشر يُظهر للمستخدم كم هو قريب من اتجاه القبلة
  Widget _buildAccuracyIndicator(double heading, bool isDark) {
    final diff = ((_qiblaAngle! - heading) % 360 + 360) % 360;
    final normalized = diff > 180 ? 360 - diff : diff;
    // normalized: 0 = متجه للقبلة تماماً، 180 = عكس القبلة

    String label;
    Color color;
    IconData icon;

    if (normalized < 5) {
      label = 'أنت متجه نحو القبلة ✓';
      color = Colors.green;
      icon = Icons.check_circle_rounded;
    } else if (normalized < 15) {
      label = 'قريب جداً من القبلة';
      color = Colors.lightGreen;
      icon = Icons.near_me_rounded;
    } else if (normalized < 45) {
      label = 'دوِّر قليلاً نحو القبلة';
      color = Colors.orange;
      icon = Icons.rotate_right_rounded;
    } else {
      label = 'أدِر الجهاز نحو الأيقونة الذهبية';
      color = Colors.red;
      icon = Icons.rotate_right_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(label,
            style: TextStyle(color: color,
                fontSize: 14, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  /// fallback إذا الجهاز ما يدعم البوصلة
  Widget _buildNoCompassFallback(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(children: [
        const Icon(Icons.compass_calibration_rounded,
            color: Colors.orange, size: 48),
        const SizedBox(height: 12),
        const Text(
          'جهازك لا يدعم البوصلة أو تحتاج لمعايرتها',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.orange,
              fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'زاوية القبلة من الشمال: ${_qiblaAngle!.toStringAsFixed(1)}°\n'
          'يمكنك استخدام بوصلة خارجية للتوجيه.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.grey[300] : Colors.grey[700]),
        ),
      ]),
    );
  }

  List<Widget> _buildDirectionLabels(bool isDark) {
    final dirs = [
      {'label': 'ش',    'angle': 0.0},
      {'label': 'ش.ش', 'angle': 45.0},
      {'label': 'ش',   'angle': 90.0},
      {'label': 'ج.ش', 'angle': 135.0},
      {'label': 'ج',   'angle': 180.0},
      {'label': 'ج.غ', 'angle': 225.0},
      {'label': 'غ',   'angle': 270.0},
      {'label': 'ش.غ', 'angle': 315.0},
    ];
    return dirs.map((d) {
      final a = (d['angle'] as double) * pi / 180;
      const r = 128.0;
      return Positioned(
        left: 150 + r * sin(a) - 13,
        top:  150 - r * cos(a) - 10,
        child: Text(d['label'] as String,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.bold,
                color: isDark ? Colors.grey[400] : Colors.grey[600])),
      );
    }).toList();
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(top: 20),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Column(children: [
        const Icon(Icons.location_off, color: Colors.red, size: 48),
        const SizedBox(height: 12),
        Text(_error, textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 14)),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _getQiblaDirection,
          icon: const Icon(Icons.refresh),
          label: const Text('إعادة المحاولة'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1b4332),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ]),
    );
  }

  Widget _buildInfoCard(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.location_on, color: Color(0xFFC5A059), size: 18),
          const SizedBox(width: 8),
          Text('موقعك: $_locationName',
              style: TextStyle(fontSize: 13,
                  color: isDark ? Colors.grey[300] : Colors.grey[700])),
        ]),
        const SizedBox(height: 8),
        Divider(color: isDark ? Colors.grey[700] : Colors.grey[300]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.mosque_rounded,
              color: Color(0xFF1b4332), size: 18),
          const SizedBox(width: 8),
          Text('الكعبة المشرفة: 21.4225°، 39.8262°',
              style: TextStyle(fontSize: 13,
                  color: isDark ? Colors.grey[300] : Colors.grey[700])),
        ]),
      ]),
    );
  }

  Widget _buildInstructions(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1b4332).withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1b4332).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('طريقة الاستخدام:',
              style: TextStyle(fontWeight: FontWeight.bold,
                  color: Color(0xFF1b4332), fontSize: 15)),
          const SizedBox(height: 10),
          _tip('أمسك الجهاز أفقياً (موازياً للأرض)'),
          _tip('أدِر جسمك ببطء حتى يصبح المؤشر أخضر'),
          _tip('الأيقونة الذهبية (الكعبة) تشير دائماً نحو القبلة'),
          _tip('إذا كانت البوصلة غير دقيقة — حرّك الجهاز على شكل رقم 8'),
          _tip('اضغط تحديث إذا تغير موقعك'),
        ],
      ),
    );
  }

  Widget _tip(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        const Icon(Icons.circle, size: 7, color: Color(0xFFC5A059)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ]),
    );
  }
}

// ===== Needle Painter — إبرة البوصلة =====
class _NeedlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // ===== النصف العلوي (نحو القبلة) - ذهبي =====
    final northPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFC5A059), Color(0xFFE8C547)],
        begin: Alignment.topCenter,
        end: Alignment.center,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final northPath = Path()
      ..moveTo(centerX, centerY - size.height * 0.45)
      ..lineTo(centerX + 8, centerY)
      ..lineTo(centerX - 8, centerY)
      ..close();
    canvas.drawPath(northPath, northPaint);

    // ظل للنصف العلوي
    final shadowPaint = Paint()
      ..color = const Color(0xFFC5A059).withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawPath(northPath, shadowPaint);

    // ===== النصف السفلي (عكس القبلة) - رمادي =====
    final southPaint = Paint()
      ..color = const Color(0xFF9E9E9E)
      ..style = PaintingStyle.fill;

    final southPath = Path()
      ..moveTo(centerX, centerY + size.height * 0.35)
      ..lineTo(centerX + 6, centerY)
      ..lineTo(centerX - 6, centerY)
      ..close();
    canvas.drawPath(southPath, southPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

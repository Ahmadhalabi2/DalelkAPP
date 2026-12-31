import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// خلفية الترويسة الخضراء المتدرجة بحواف سفلية مستديرة.
class HeroBackground extends StatelessWidget {
  final double height;
  final double radius;
  final CustomPainter painter;

  const HeroBackground({
    super.key,
    required this.height,
    required this.radius,
    required this.painter,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark ? kHeroGradientDark : kHeroGradientLight,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: CustomPaint(painter: painter),
      ),
    );
  }
}

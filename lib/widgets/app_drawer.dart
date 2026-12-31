import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/theme_service.dart';
import '../theme/app_colors.dart';


// ─────────────────────────────────────────────
//  Menu data
// ─────────────────────────────────────────────
class _DrawerItem {
  final String  label;
  final IconData icon;
  final String  route;
  const _DrawerItem(this.label, this.icon, this.route);
}

const _mainItems = [
  _DrawerItem('الرئيسية',           Icons.home_rounded,         '/home'),
  _DrawerItem('القرآن الكريم',      Icons.menu_book_rounded,    '/quran'),
  _DrawerItem('المسبحة الإلكترونية',Icons.rotate_right_rounded, '/masbaha'),
];

const _islamicItems = [
  _DrawerItem('الأذكار اليومية',    Icons.auto_stories_rounded,    '/azkar'),
  _DrawerItem('أوقات الصلاة',       Icons.schedule_rounded,        '/prayer-times'),
  _DrawerItem('الأدعية المأثورة',   Icons.favorite_rounded,        '/duaa'),
  _DrawerItem('أسماء الله الحسنى',  Icons.star_rounded,            '/asma-allah'),
  _DrawerItem('اتجاه القبلة',       Icons.explore_rounded,         '/qibla'),
  _DrawerItem('المناسبات الإسلامية',Icons.calendar_month_rounded,  '/islamic-calendar'),
  _DrawerItem('اختبار إسلامي',      Icons.quiz_rounded,            '/quiz'),
  _DrawerItem('تتبع الختمات',       Icons.track_changes_rounded,   '/quran-tracker'),
];

const _settingsItems = [
  _DrawerItem('الإعدادات', Icons.settings_rounded,       '/settings'),
  _DrawerItem('من نحن',    Icons.info_outline_rounded,   '/about'),
  _DrawerItem('اتصل بنا', Icons.email_outlined,          '/contact'),
];

// ─────────────────────────────────────────────
//  Widget
// ─────────────────────────────────────────────
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark       = Theme.of(context).brightness == Brightness.dark;
    final themeService = context.watch<ThemeService>();

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF111111) : const Color(0xFFF3F0EB),
        ),
        child: Column(
          children: [
            // ── Header ──────────────────────────
            _buildHeader(isDark),

            // ── Menu ────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                children: [
                  _sectionLabel('الرئيسية', isDark),
                  ..._mainItems.map(
                      (i) => _DrawerTile(item: i, isDark: isDark)),

                  const SizedBox(height: 6),
                  _sectionLabel('إسلاميات', isDark),
                  ..._islamicItems.map(
                      (i) => _DrawerTile(item: i, isDark: isDark)),

                  const SizedBox(height: 6),
                  _sectionLabel('أخرى', isDark),
                  ..._settingsItems.map(
                      (i) => _DrawerTile(item: i, isDark: isDark)),

                  const SizedBox(height: 16),

                  // ── Dark mode toggle ──────────
                  _buildThemeToggle(isDark, themeService),

                  const SizedBox(height: 16),

                  // ── Version ──────────────────
                  _buildVersionBadge(isDark),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header ──────────────────────────────────
  Widget _buildHeader(bool isDark) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1b4332),
            Color(0xFF2d6a4f),
            Color(0xFF40916c),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          // background pattern
          Positioned.fill(
            child: CustomPaint(
              painter: _DrawerHeaderPainter(),
            ),
          ),

          // content
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // logo circle
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [
                        Color(0xFF40916c),
                        Color(0xFF1b4332),
                      ],
                    ),
                    border: Border.all(
                        color: kAccent.withValues(alpha: 0.5), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: kAccent.withValues(alpha: 0.3),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.mosque_rounded,
                      color: kAccent, size: 32),
                ),

                const SizedBox(height: 14),

                // app name
                const Text(
                  'دليلك',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 30,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    shadows: [
                      Shadow(color: Colors.black26, blurRadius: 8),
                    ],
                  ),
                ),

                const SizedBox(height: 4),

                // tagline
                Row(
                  children: [
                    Container(
                      width: 3,
                      height: 14,
                      decoration: BoxDecoration(
                        color: kAccent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'تطبيقك الإسلامي الشامل',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Section label ────────────────────────────
  Widget _sectionLabel(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: isDark ? Colors.grey[600] : Colors.grey[500],
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
          fontFamily: 'Cairo',
        ),
      ),
    );
  }

  // ─── Dark mode toggle ─────────────────────────
  Widget _buildThemeToggle(bool isDark, ThemeService themeService) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        themeService.toggle();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : Colors.black.withValues(alpha: 0.06),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: kAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                color: kAccent,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isDark ? 'الوضع الليلي' : 'الوضع النهاري',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.grey[300] : Colors.grey[700],
                ),
              ),
            ),
            // custom toggle
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 44,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: isDark ? kPrimary : Colors.grey[300],
              ),
              child: Stack(
                children: [
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    alignment: isDark
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 20,
                      height: 20,
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? kAccent : Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Version badge ────────────────────────────
  Widget _buildVersionBadge(bool isDark) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: kPrimary.withValues(alpha: isDark ? 0.2 : 0.07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: kPrimary.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mosque_rounded,
                color: kAccent, size: 13),
            const SizedBox(width: 7),
            Text(
              'دليلك · الإصدار 3.0',
              style: TextStyle(
                color: isDark ? Colors.grey[500] : Colors.grey[500],
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Drawer tile
// ─────────────────────────────────────────────
class _DrawerTile extends StatelessWidget {
  final _DrawerItem item;
  final bool isDark;
  const _DrawerTile({required this.item, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.of(context)?.settings.name;
    final isActive     = currentRoute == item.route;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
            if (!isActive) Navigator.pushReplacementNamed(context, item.route);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: isActive
                  ? kPrimary.withValues(alpha: isDark ? 0.25 : 0.09)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: isActive
                  ? Border.all(
                      color: kPrimary.withValues(alpha: isDark ? 0.4 : 0.2),
                      width: 1,
                    )
                  : null,
            ),
            child: Row(
              children: [
                // icon box
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isActive
                        ? kPrimary
                        : kPrimary.withValues(alpha: isDark ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    item.icon,
                    size: 17,
                    color: isActive
                        ? Colors.white
                        : (isDark ? Colors.grey[300] : kPrimary),
                  ),
                ),

                const SizedBox(width: 13),

                // label
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive
                          ? kPrimary
                          : (isDark ? Colors.grey[300] : Colors.grey[700]),
                    ),
                  ),
                ),

                // active indicator / arrow
                if (isActive)
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: kAccent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.check_rounded,
                        color: Colors.white, size: 11),
                  )
                else
                  Icon(
                    Icons.chevron_left_rounded,
                    color: isDark ? Colors.grey[700] : Colors.grey[400],
                    size: 18,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Painter for drawer header background
// ─────────────────────────────────────────────
class _DrawerHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // concentric circles bottom-right
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(
        Offset(size.width, size.height),
        i * 50.0,
        paint,
      );
    }

    // top-left corner arcs
    final paint2 = Paint()
      ..color = const Color(0xFFC5A059).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(
        Offset(0, 0),
        i * 45.0,
        paint2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

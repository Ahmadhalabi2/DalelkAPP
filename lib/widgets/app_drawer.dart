import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import '../services/theme_service.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeService = context.watch<ThemeService>();

    return Drawer(
      backgroundColor:
          isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF8F9FA),
      child: Column(
        children: [
          // ===== Header =====
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 70, 20, 28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1b4332), Color(0xFF2d6a4f), Color(0xFF40916c)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1b4332).withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: const Color(0xFFC5A059).withOpacity(0.5),
                        width: 2),
                  ),
                  child: const Icon(Icons.mosque_rounded,
                      color: Color(0xFFC5A059), size: 38),
                ),
                const SizedBox(height: 16),
                const Text(
                  'دليلك',
                  style: TextStyle(
                    fontSize: 26,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Amiri',
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'تطبيقك الإسلامي الشامل',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),

          // ===== Menu Items =====
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              children: [
                _sectionTitle('القائمة الرئيسية', isDark),
                _drawerItem(context, 'الرئيسية', Icons.home_rounded, '/home', isDark),
                _drawerItem(context, 'القرآن الكريم', Icons.menu_book_rounded, '/quran', isDark),
                _drawerItem(context, 'المسبحة الإلكترونية', Icons.rotate_right_rounded, '/masbaha', isDark),

                const SizedBox(height: 8),
                _sectionTitle('إسلاميات', isDark),
                _drawerItem(context, 'الأذكار اليومية', Icons.auto_stories_rounded, '/azkar', isDark),
                _drawerItem(context, 'أوقات الصلاة', Icons.schedule_rounded, '/prayer-times', isDark),
                _drawerItem(context, 'الأدعية المأثورة', Icons.favorite_rounded, '/duaa', isDark),
                _drawerItem(context, 'أسماء الله الحسنى', Icons.star_rounded, '/asma-allah', isDark),
                _drawerItem(context, 'اتجاه القبلة', Icons.explore_rounded, '/qibla', isDark),
                _drawerItem(context, 'المناسبات الإسلامية', Icons.calendar_month_rounded, '/islamic-calendar', isDark),
                _drawerItem(context, 'اختبار إسلامي', Icons.quiz_rounded, '/quiz', isDark),
                _drawerItem(context, 'تتبع الختمات', Icons.track_changes_rounded, '/quran-tracker', isDark),

                const SizedBox(height: 8),
                _sectionTitle('إعدادات ومعلومات', isDark),
                _drawerItem(context, 'الإعدادات', Icons.settings_rounded, '/settings', isDark),
                _drawerItem(context, 'من نحن', Icons.info_outline_rounded, '/about', isDark),
                _drawerItem(context, 'اتصل بنا', Icons.email_outlined, '/contact', isDark),

                const SizedBox(height: 16),

                // Dark mode quick toggle
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Material(
                    color: isDark
                        ? const Color(0xFF2A2A2A)
                        : Colors.grey[100],
                    borderRadius: BorderRadius.circular(14),
                    child: SwitchListTile(
                      title: Text(
                        isDark ? 'الوضع الليلي' : 'الوضع النهاري',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.grey[300] : Colors.grey[700],
                        ),
                      ),
                      secondary: Icon(
                        isDark ? Icons.dark_mode : Icons.light_mode,
                        color: const Color(0xFFC5A059),
                        size: 22,
                      ),
                      value: themeService.isDark,
                      activeColor: const Color(0xFF1b4332),
                      dense: true,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      onChanged: (_) => themeService.toggle(),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Version
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color:
                          const Color(0xFF1b4332).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.favorite,
                            color: Color(0xFFC5A059), size: 14),
                        SizedBox(width: 7),
                        Text(
                          'الإصدار 2.0.0',
                          style: TextStyle(
                            color: Color(0xFF1b4332),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
      child: Text(
        title,
        style: TextStyle(
          color: isDark ? Colors.grey[500] : Colors.grey[500],
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _drawerItem(BuildContext context, String title, IconData icon,
      String route, bool isDark) {
    final currentRoute = ModalRoute.of(context)?.settings.name;
    final isActive = currentRoute == route;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.pop(context);
            if (!isActive) Navigator.pushReplacementNamed(context, route);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isActive
                  ? const Color(0xFF1b4332).withOpacity(isDark ? 0.3 : 0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: isActive
                  ? Border.all(
                      color:
                          const Color(0xFF1b4332).withOpacity(0.2))
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFF1b4332)
                        : const Color(0xFF1b4332).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon,
                      color: isActive
                          ? Colors.white
                          : const Color(0xFF1b4332),
                      size: 18),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: isActive
                          ? const Color(0xFF1b4332)
                          : isDark
                              ? Colors.grey[300]
                              : Colors.grey[700],
                      fontSize: 14,
                      fontWeight: isActive
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                if (isActive)
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC5A059),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.check,
                        color: Colors.white, size: 12),
                  )
                else
                  Icon(Icons.chevron_left_rounded,
                      color: isDark
                          ? Colors.grey[600]
                          : Colors.grey[400],
                      size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;

  const BottomNavBar({super.key, required this.currentIndex});

  static const List<_NavItem> _items = [
    _NavItem(icon: FontAwesomeIcons.bookQuran, label: 'القرآن', route: '/quran', index: 0),
    _NavItem(icon: FontAwesomeIcons.circleNotch, label: 'المسبحة', route: '/masbaha', index: 1),
    _NavItem(icon: FontAwesomeIcons.house, label: 'الرئيسية', route: '/home', index: 2),
    _NavItem(icon: FontAwesomeIcons.handsPraying, label: 'الأذكار', route: '/azkar', index: 3),
    _NavItem(icon: FontAwesomeIcons.clock, label: 'الصلاة', route: '/prayer-times', index: 4),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final inactiveColor = isDark ? Colors.grey[500]! : Colors.grey[500]!;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _items.map((item) {
              final isActive = currentIndex == item.index;
              return _buildNavItem(context, item, isActive, inactiveColor, isDark);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    _NavItem item,
    bool isActive,
    Color inactiveColor,
    bool isDark,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!isActive) {
          Navigator.pushReplacementNamed(context, item.route);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFF1b4332).withOpacity(isDark ? 0.3 : 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              item.icon,
              size: 20,
              color: isActive ? const Color(0xFF1b4332) : inactiveColor,
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                color: isActive ? const Color(0xFF1b4332) : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String route;
  final int index;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
    required this.index,
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../theme/app_colors.dart';


// ─────────────────────────────────────────────
//  BottomNavBar  — يختفي تلقائياً عند السكرول للأسفل
//  لا يحتاج أي تغيير في الشاشات الحالية
// ─────────────────────────────────────────────
class BottomNavBar extends StatefulWidget {
  final int currentIndex;
  const BottomNavBar({super.key, required this.currentIndex});

  static const _items = [
    _NavItem(FontAwesomeIcons.bookQuran,    'القرآن',  '/quran',        0),
    _NavItem(FontAwesomeIcons.circleNotch,  'المسبحة', '/masbaha',      1),
    _NavItem(FontAwesomeIcons.house,        'الرئيسية','/home',         2),
    _NavItem(FontAwesomeIcons.handsPraying, 'الأذكار', '/azkar',        3),
    _NavItem(FontAwesomeIcons.clock,        'الصلاة',  '/prayer-times', 4),
  ];

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  bool _visible = true;
  ScrollController? _scrollCtrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // فك الاشتراك القديم
    _scrollCtrl?.removeListener(_onScroll);
    // اشترك في PrimaryScrollController (يُضبط تلقائياً من ListView/CustomScrollView)
    _scrollCtrl = PrimaryScrollController.maybeOf(context);
    _scrollCtrl?.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl == null) return;
    final delta = _scrollCtrl!.position.userScrollDirection;
    if (delta == ScrollDirection.reverse && _visible) {
      setState(() => _visible = false);
    } else if (delta == ScrollDirection.forward && !_visible) {
      setState(() => _visible = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedSlide(
      offset: _visible ? Offset.zero : const Offset(0, 1.0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeInOut,
      child: AnimatedOpacity(
        opacity: _visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF161616) : Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: BottomNavBar._items.map((item) {
                  final isActive = widget.currentIndex == item.index;
                  return _NavButton(item: item, isActive: isActive, isDark: isDark);
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Nav button
// ─────────────────────────────────────────────
class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final bool isDark;

  const _NavButton({
    required this.item,
    required this.isActive,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isCenter = item.index == 2;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!isActive) {
          HapticFeedback.selectionClick();
          Navigator.pushReplacementNamed(context, item.route);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutBack,
        padding: EdgeInsets.symmetric(
          horizontal: isCenter ? 18 : 12,
          vertical:   isCenter ? 10 : 8,
        ),
        decoration: isCenter
            ? BoxDecoration(
                gradient: isActive
                    ? const LinearGradient(
                        colors: [Color(0xFF1b4332), Color(0xFF2d6a4f)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isActive
                    ? null
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : kPrimary.withValues(alpha: 0.06)),
                borderRadius: BorderRadius.circular(20),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: kPrimary.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              )
            : BoxDecoration(
                color: isActive
                    ? kPrimary.withValues(alpha: isDark ? 0.25 : 0.08)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isActive ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                item.icon,
                size: isCenter ? 22 : 19,
                color: isActive
                    ? (isCenter ? Colors.white : kPrimary)
                    : (isDark ? Colors.grey[500]! : Colors.grey[500]!),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w400,
                color: isActive
                    ? (isCenter ? Colors.white : kPrimary)
                    : (isDark ? Colors.grey[500]! : Colors.grey[500]!),
                fontFamily: 'Cairo',
              ),
              child: Text(item.label),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String   label;
  final String   route;
  final int      index;
  const _NavItem(this.icon, this.label, this.route, this.index);
}

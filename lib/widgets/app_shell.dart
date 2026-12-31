import 'package:flutter/material.dart';
import '../screens/azkar_screen.dart';
import '../screens/home_screen.dart';
import '../screens/more_screen.dart';
import '../screens/prayer_times_screen.dart';
import '../screens/quran_screen.dart';
import 'kit.dart';

/// الهيكل الرئيسي: خمس تبويبات تُبنى عند أول زيارة ثم تبقى حيّة،
/// فلا يُعاد بناء الشاشة وتحميل بياناتها مع كل تنقّل.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  static const _tabs = ['/home', '/quran', '/prayer-times', '/azkar', '/more'];
  static final _index = ValueNotifier(0);

  /// ينتقل إلى التبويب إن كان المسار تبويباً.
  static bool select(String route) {
    final i = _tabs.indexOf(route);
    if (i >= 0) _index.value = i;
    return i >= 0;
  }

  static void go(BuildContext context, String route) {
    if (!select(route)) Navigator.pushNamed(context, route);
  }

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _screens = [
    HomeScreen(), QuranScreen(), PrayerTimesScreen(), AzkarScreen(), MoreScreen(),
  ];
  final _visited = <int>{};

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: AppShell._index,
        builder: (context, index, _) {
          _visited.add(index);
          return PopScope(
            canPop: index == 0,
            onPopInvokedWithResult: (popped, _) {
              if (!popped) AppShell._index.value = 0;
            },
            child: Scaffold(
              body: IndexedStack(index: index, children: [
                for (final (i, s) in _screens.indexed)
                  _visited.contains(i) ? s : const SizedBox.shrink(),
              ]),
              bottomNavigationBar: DecoratedBox(
                decoration: BoxDecoration(
                    border: Border(
                        top: BorderSide(color: context.palette.line))),
                child: NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: (i) => AppShell._index.value = i,
                  destinations: const [
                    NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home_rounded),
                        label: 'الرئيسية'),
                    NavigationDestination(
                        icon: Icon(Icons.menu_book_outlined),
                        selectedIcon: Icon(Icons.menu_book_rounded),
                        label: 'القرآن'),
                    NavigationDestination(
                        icon: Icon(Icons.schedule_outlined),
                        selectedIcon: Icon(Icons.schedule_rounded),
                        label: 'الصلاة'),
                    NavigationDestination(
                        icon: Icon(Icons.wb_twilight_outlined),
                        selectedIcon: Icon(Icons.wb_twilight_rounded),
                        label: 'الأذكار'),
                    NavigationDestination(
                        icon: Icon(Icons.grid_view_outlined),
                        selectedIcon: Icon(Icons.grid_view_rounded),
                        label: 'المزيد'),
                  ],
                ),
              ),
            ),
          );
        },
      );
}

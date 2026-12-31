import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/quran_screen.dart';
import 'screens/surah_detail_screen.dart';
import 'screens/other_screens.dart';
import 'screens/masbaha_screen.dart';
import 'screens/azkar_screen.dart';
import 'screens/prayer_times_screen.dart';
import 'screens/asma_allah_screen.dart';
import 'screens/qibla_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/islamic_calendar_screen.dart';
import 'screens/islamic_quiz_screen.dart';
import 'screens/quran_tracker_screen.dart';
import 'screens/quran_search_screen.dart';
import 'services/theme_service.dart';
import 'services/quran_audio_service.dart';
import 'services/notification_service.dart';
import 'services/review_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // تثبيت الاتجاه الرأسي
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeService()),
        ChangeNotifierProvider(create: (_) => QuranAudioService()..init()),
      ],
      child: const DalelkApp(),
    ),
  );
  // طلب التقييم بعد عدة أيام
  ReviewService.checkAndRequestReview();
}

class DalelkApp extends StatelessWidget {
  const DalelkApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeService = context.watch<ThemeService>();
    return MaterialApp(
      title: 'دليلك',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeService.lightTheme,
      darkTheme: ThemeService.darkTheme,
      themeMode: themeService.themeMode,
      // ── أداء: انتقالات أسرع ──
      builder: (context, child) => RepaintBoundary(child: child!),
      initialRoute: '/',
      // ── Page transition أسرع وأنعم ──
      onGenerateRoute: (settings) {
        // ── Quran page routes ──
        if (settings.name?.startsWith('/quran/page/') ?? false) {
          final pageNumber = int.tryParse(settings.name!.split('/').last);
          if (pageNumber != null) {
            return _smoothRoute(SurahDetailScreen(pageNumber: pageNumber));
          }
        } else if (settings.name?.startsWith('/quran/') ?? false) {
          final id = int.tryParse(settings.name!.split('/').last);
          if (id != null) {
            return _smoothRoute(SurahDetailScreen(surahNumber: id));
          }
        }

        // ── Named routes ──
        final routes = <String, Widget Function()>{
          '/': ()                => const SplashScreen(),
          '/home': ()            => const HomeScreen(),
          '/quran': ()           => const QuranScreen(),
          '/masbaha': ()         => const MasbahaScreen(),
          '/azkar': ()           => const AzkarScreen(),
          '/prayer-times': ()    => const PrayerTimesScreen(),
          '/duaa': ()            => const DuaaScreen(),
          '/about': ()           => const AboutScreen(),
          '/contact': ()         => const ContactScreen(),
          '/asma-allah': ()      => const AsmaAllahScreen(),
          '/qibla': ()           => const QiblaScreen(),
          '/settings': ()        => const SettingsScreen(),
          '/islamic-calendar': ()=> const IslamicCalendarScreen(),
          '/quiz': ()            => const IslamicQuizScreen(),
          '/quran-tracker': ()   => const QuranTrackerScreen(),
          '/quran-search': ()    => const QuranSearchScreen(),
        };

        final builder = routes[settings.name];
        if (builder != null) return _smoothRoute(builder());
        return null;
      },
    );
  }

  /// انتقال سريع 220ms مع fade بدل الـ default 300ms
  static PageRouteBuilder _smoothRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, _, _) => page,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(
            parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );
  }
}

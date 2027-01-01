import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/eid_screen.dart';
import 'screens/islamic_calendar_screen.dart';
import 'screens/islamic_quiz_screen.dart';
import 'screens/masbaha_screen.dart';
import 'screens/memorize_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/qibla_screen.dart';
import 'screens/quran_search_screen.dart';
import 'screens/quran_tracker_screen.dart';
import 'screens/ramadan_screen.dart';
import 'screens/reader_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/simple_screens.dart';
import 'services/hijri_service.dart';
import 'services/khatma_plan.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/prayer_state.dart';
import 'services/prayer_times_service.dart';
import 'services/quran_api.dart';
import 'services/quran_audio_service.dart';
import 'services/reader_settings.dart';
import 'services/reading_progress.dart';
import 'services/review_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';
import 'widgets/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    for (final f in ['Amiri', 'AmiriQuran', 'ReemKufi', 'DalelkSans']) {
      yield LicenseEntryWithLineBreaks(
          [f], await rootBundle.loadString('assets/fonts/$f-OFL.txt'));
    }
  });

  QuranAudioService().init();
  await startApp();
}

/// يبني التطبيق من المحفوظ. يُستدعى أيضاً بعد استعادة نسخة احتياطية، فيبدأ كل شيء من جديد.
Future<void> startApp() async {
  if (navigatorKey.currentState != null) {
    // مفتاح التنقل عام، فلولا هذا لانتقلت الشاشات القديمة كما هي إلى التطبيق الجديد
    runApp(const SizedBox());
    await WidgetsBinding.instance.endOfFrame;
  }
  // الإعدادات تُقرأ قبل أول إطار (ملف محلي صغير) فلا يومض المظهر أو المدينة
  final prefs = await SharedPreferences.getInstance();
  HijriService.read(prefs);
  ReadingProgress.read(prefs);
  KhatmaPlan.read(prefs);
  final location = await PrayerTimesService.savedLocation();
  // من حدّث وكان يستخدم التطبيق لا يرى شاشة البداية
  final started = prefs.getBool(OnboardingScreen.doneKey) ??
      (location != null || prefs.containsKey('permissions_requested'));

  runApp(MultiProvider(
    key: UniqueKey(),
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeService(ThemeService.read(prefs))),
      ChangeNotifierProvider(create: (_) => ReaderSettings(prefs)),
      ChangeNotifierProvider(create: (_) => PrayerState(location)),
      ChangeNotifierProvider.value(value: QuranAudioService()),
    ],
    child: DalelkApp(home: started ? const AppShell() : const OnboardingScreen()),
  ));

  WidgetsBinding.instance.addPostFrameCallback((_) => _afterFirstFrame());
}

/// كل ما لا تحتاجه الشاشة الأولى يعمل بعد ظهورها.
Future<void> _afterFirstFrame() async {
  QuranApi.load().ignore();
  try {
    await NotificationService.openLaunchRoute();
    await Future<void>.delayed(const Duration(seconds: 2));
    // تجديد الجدولة في كل فتح: يمدّد الأيام القادمة ويصلح أي نقص
    await _adoptLocation();
    await NotificationService.scheduleAzkar();
    await NotificationService.schedulePrayers();
  } catch (e) {
    debugPrint('Notifications bootstrap failed: $e');
  }
  await ReviewService.checkAndRequestReview();
}

/// من حدّث من إصدار لم يحفظ موقعه وإذنه ممنوح: نحدده دون سؤال، وإلا بقي بلا تنبيهات صلاة.
Future<void> _adoptLocation() async {
  final context = navigatorKey.currentContext;
  if (context == null) return;
  final prayer = context.read<PrayerState>();
  if (prayer.location != null) return;
  try {
    if (!await LocationService.allowed) return;
    final loc = await LocationService.locate();
    // ربما اختار المستخدم مدينة أثناء الانتظار
    if (prayer.location == null) await prayer.setLocation(loc);
  } catch (e) {
    debugPrint('Location adoption failed: $e');
  }
}

class DalelkApp extends StatelessWidget {
  final Widget home;
  const DalelkApp({super.key, required this.home});

  static final _light = buildTheme(Brightness.light);
  static final _dark = buildTheme(Brightness.dark);

  static final _routes = <String, WidgetBuilder>{
    '/masbaha': (_) => const MasbahaScreen(),
    '/duaa': (_) => const DuaaScreen(),
    '/asma-allah': (_) => const AsmaAllahScreen(),
    '/qibla': (_) => const QiblaScreen(),
    '/ramadan': (_) => const RamadanScreen(),
    '/eid': (_) => const EidScreen(),
    '/islamic-calendar': (_) => const IslamicCalendarScreen(),
    '/memorize': (_) => const MemorizeScreen(),
    '/quran-tracker': (_) => const QuranTrackerScreen(),
    '/quran-search': (_) => const QuranSearchScreen(),
    '/quiz': (_) => const IslamicQuizScreen(),
    '/settings': (_) => const SettingsScreen(),
    '/about': (_) => const AboutScreen(),
    '/contact': (_) => const ContactScreen(),
  };

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'دليلك',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: _light,
        darkTheme: _dark,
        themeMode: context.watch<ThemeService>().themeMode,
        locale: const Locale('ar', 'EG'), // أرقام عربية في منتقي الوقت أيضاً
        supportedLocales: const [Locale('ar', 'EG')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: home,
        // في المتصفح على شاشة عريضة: بعرض هاتف في الوسط
        builder: (context, child) => kIsWeb
            ? ColoredBox(
                color: kPetrol,
                child: Center(
                  child: SizedBox(
                    width: min(MediaQuery.sizeOf(context).width, 480),
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                          size: Size(min(MediaQuery.sizeOf(context).width, 480),
                              MediaQuery.sizeOf(context).height)),
                      child: ClipRect(child: child!),
                    ),
                  ),
                ),
              )
            : child!,
        onGenerateRoute: (settings) {
          final name = settings.name ?? '';
          final builder = _routes[name] ?? _quranRoute(name);
          return builder == null
              ? null
              : MaterialPageRoute<void>(builder: builder, settings: settings);
        },
      );

  /// ‎/quran/page/50 أو ‎/quran/18
  static WidgetBuilder? _quranRoute(String name) {
    final parts = name.split('/');
    if (parts.length < 3 || parts[1] != 'quran') return null;
    final n = int.tryParse(parts.last);
    if (n == null) return null;
    return (_) => parts[2] == 'page'
        ? ReaderScreen(page: n)
        : ReaderScreen(surah: n);
  }
}

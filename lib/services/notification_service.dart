import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../data/azkar_data.dart';
import 'prayer_times_service.dart';

/// مفتاح التنقل العام — يُستخدم لفتح الشاشة المناسبة عند الضغط على إشعار.
final navigatorKey = GlobalKey<NavigatorState>();

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _morningId = 1001;
  static const _eveningId = 1002;
  static const _sleepId = 1003;
  static const _fridayId = 2001;
  static const _prayerIds = {
    'الفجر': 2010,
    'الظهر': 2020,
    'العصر': 2030,
    'المغرب': 2040,
    'العشاء': 2050,
  };
  static const _prayerDays = 7;
  static const _offsetKey = 'prayer_notification_offset';

  static const _azkarChannel = AndroidNotificationChannel(
    'azkar_channel', 'أذكار اليومية',
    description: 'إشعارات أذكار الصباح والمساء والنوم',
    importance: Importance.max,
  );
  static const _prayerChannel = AndroidNotificationChannel(
    'prayer_channel', 'مواقيت الصلاة',
    description: 'إشعارات أوقات الصلوات الخمس',
    importance: Importance.max,
  );
  static const _fridayChannel = AndroidNotificationChannel(
    'friday_channel', 'تذكير الجمعة',
    description: 'تذكير يوم الجمعة بقراءة سورة الكهف',
    importance: Importance.high,
  );
  static const _generalChannel = AndroidNotificationChannel(
    'dalelk_channel', 'دليلك الإشعارات',
    description: 'إشعارات تطبيق دليلك',
    importance: Importance.max,
  );

  // ─── التهيئة ─────────────────────────────────
  static Future<void>? _ready;

  /// يجب أن تعمل في كل تشغيل للتطبيق: المنطقة الزمنية تعيش في الذاكرة فقط.
  /// الاستدعاء المتكرر آمن، وإذا فشلت تُعاد المحاولة في الاستدعاء التالي.
  static Future<void> init() => _ready ??= _init().catchError((Object e) {
        _ready = null;
        throw e;
      });

  static Future<void> _init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(_deviceLocation());

    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => openRoute(r.payload),
    );

    final android = _android;
    if (android != null) {
      for (final c in [
        _azkarChannel, _prayerChannel, _fridayChannel, _generalChannel,
      ]) {
        await android.createNotificationChannel(c);
      }
    }
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// منطقة تطابق إزاحة الجهاز الآن وفي الشتاء والصيف، لتصح مع التوقيت الصيفي.
  static tz.Location _deviceLocation() {
    final now = DateTime.now();
    final samples = [now, DateTime(now.year, 1, 1), DateTime(now.year, 7, 1)];
    tz.Location? sameNow;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      bool matches(DateTime d) =>
          tz.TZDateTime.from(d, loc).timeZoneOffset == d.timeZoneOffset;
      if (!matches(now)) continue;
      if (samples.every(matches)) return loc;
      sameNow ??= loc;
    }
    return sameNow ?? tz.UTC;
  }

  static void openRoute(String? route) {
    if (route == null || !route.startsWith('/')) return;
    navigatorKey.currentState?.pushNamed(route);
  }

  // ─── الأذونات ────────────────────────────────
  static Future<Map<String, bool>> getPermissionsStatus() async => {
        'notification': await Permission.notification.isGranted,
        'exactAlarm': await Permission.scheduleExactAlarm.isGranted,
        'battery': await Permission.ignoreBatteryOptimizations.isGranted,
      };

  static Future<void> requestPermissions() async {
    await Permission.notification.request();
    for (final p in [
      Permission.scheduleExactAlarm,
      Permission.ignoreBatteryOptimizations,
    ]) {
      if (!await p.isGranted) await p.request();
    }
  }

  // ─── أدوات الجدولة ───────────────────────────
  static NotificationDetails _details(
          AndroidNotificationChannel c, String body) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          c.id, c.name,
          channelDescription: c.description,
          importance: c.importance,
          priority: Priority.max,
          icon: '@mipmap/ic_launcher',
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(),
      );

  static Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime at,
    required AndroidNotificationChannel channel,
    required String route,
    DateTimeComponents? repeat,
  }) async {
    // بدون إذن التنبيه الدقيق ترفض أندرويد الجدولة؛ إشعار تقريبي أفضل من لا شيء
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    await _plugin.zonedSchedule(
      id, title, body, at,
      _details(channel, body),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: repeat,
      payload: route,
    );
  }

  /// أول موعد قادم لهذه الساعة، وفي يوم أسبوع محدد إن طُلب.
  @visibleForTesting
  static tz.TZDateTime nextTime(tz.TZDateTime now, int hour, int minute,
      {int? weekday}) {
    for (var i = 0;; i++) {
      final t = tz.TZDateTime(
          now.location, now.year, now.month, now.day + i, hour, minute);
      if (t.isAfter(now) && (weekday == null || t.weekday == weekday)) {
        return t;
      }
    }
  }

  // ─── الأذكار والجمعة ─────────────────────────
  /// تجدول الأذكار وتذكير الجمعة حسب إعدادات المستخدم.
  static Future<void> scheduleAzkar() async {
    await init();
    final prefs = await SharedPreferences.getInstance();
    final now = tz.TZDateTime.now(tz.local);

    Future<void> daily(int id, String key, String title, List<String> azkar,
        int defaultHour) async {
      await _plugin.cancel(id);
      if (!(prefs.getBool('notif_$key') ?? true)) return;
      await _schedule(
        id: id,
        title: title,
        body: getRandomAzkar(azkar),
        at: nextTime(now, prefs.getInt('notif_${key}_hour') ?? defaultHour,
            prefs.getInt('notif_${key}_min') ?? 0),
        channel: _azkarChannel,
        route: '/azkar',
        repeat: DateTimeComponents.time,
      );
    }

    await daily(_morningId, 'morning', '🌅 أذكار الصباح', morningAzkar, 6);
    await daily(_eveningId, 'evening', '🌙 أذكار المساء', eveningAzkar, 18);
    await daily(_sleepId, 'sleep', '💤 أذكار النوم', sleepAzkar, 22);

    await _plugin.cancel(_fridayId);
    if (prefs.getBool('notif_friday') ?? true) {
      await _schedule(
        id: _fridayId,
        title: '🌟 يوم الجمعة المبارك',
        body:
            'لا تنسَ قراءة سورة الكهف اليوم — والإكثار من الصلاة على النبي ﷺ',
        at: nextTime(now, prefs.getInt('notif_friday_hour') ?? 8,
            prefs.getInt('notif_friday_min') ?? 0,
            weekday: DateTime.friday),
        channel: _fridayChannel,
        route: '/quran/18',
        repeat: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  // ─── الصلاة ──────────────────────────────────
  static Future<void> saveOffset(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_offsetKey, minutes);
  }

  /// تجدول صلوات الأيام السبعة القادمة، كل يوم بمواقيته الفعلية.
  /// لا تفعل شيئاً إذا لم يُحدَّد الموقع بعد.
  static Future<void> schedulePrayers() async {
    final loc = await PrayerTimesService.savedLocation();
    if (loc == null) return;
    await init();
    final prefs = await SharedPreferences.getInstance();
    final offset = prefs.getInt(_offsetKey) ?? 0;
    final now = DateTime.now();

    for (var day = 0; day < _prayerDays; day++) {
      final prayers = PrayerTimesService.calculate(
          loc, DateTime(now.year, now.month, now.day + day));
      for (final p in prayers.five.entries) {
        final id = _prayerIds[p.key]! + day;
        await _plugin.cancel(id);
        final at = p.value.subtract(Duration(minutes: offset));
        if (!at.isAfter(now)) continue;
        await _schedule(
          id: id,
          title: offset > 0
              ? '🕌 اقتربت صلاة ${p.key}'
              : '🕌 حان وقت صلاة ${p.key}',
          body: offset > 0
              ? 'بقي $offset دقيقة على صلاة ${p.key}'
              : 'الله أكبر، الله أكبر.. حان الآن موعد صلاة ${p.key}',
          at: tz.TZDateTime.from(at, tz.local),
          channel: _prayerChannel,
          route: '/prayer-times',
        );
      }
    }
  }

  // ─── إشعار فوري ──────────────────────────────
  static Future<void> show(String title, String body, {String? route}) async {
    await init();
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000) + 10000,
      title, body,
      _details(_generalChannel, body),
      payload: route,
    );
  }
}

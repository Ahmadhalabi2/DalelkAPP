import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../theme/app_theme.dart';
import '../utils/arabic_format.dart';
import '../widgets/app_shell.dart';
import 'hijri_service.dart';
import 'prayer_times_service.dart';

/// مفتاح التنقل العام — يُستخدم لفتح الشاشة المناسبة عند الضغط على إشعار.
final navigatorKey = GlobalKey<NavigatorState>();

class NotificationService {
  /// المتصفح لا يدعم التنبيهات المجدولة.
  static const supported = !kIsWeb;

  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _morningId = 1001;
  static const _eveningId = 1002;
  static const _sleepId = 1003;
  static const _fridayId = 2001;
  static const _dayBase = 3000; // 3000 + اليوم × 10 + النوع
  static const _suhoor = 5, _evening = 6, _eid = 7, _renew = 8;
  static const _testId = 9000;

  /// أيام الصلوات المجدولة مسبقاً. تتجدد مع كل فتح للتطبيق، وآخرها تذكير بفتحه.
  /// آيفون لا يقبل أكثر من 64 إشعاراً معلّقاً لكل تطبيق.
  static int get _prayerDays =>
      defaultTargetPlatform == TargetPlatform.iOS ? 9 : 14;

  /// مفتاح الإعداد لكل صلاة.
  static const prayerKeys = {
    'الفجر': 'notif_fajr',
    'الظهر': 'notif_dhuhr',
    'العصر': 'notif_asr',
    'المغرب': 'notif_maghrib',
    'العشاء': 'notif_isha',
  };
  static const suhoorKey = 'notif_suhoor';
  static const seasonKey = 'notif_season';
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
  static const _seasonChannel = AndroidNotificationChannel(
    'season_channel', 'رمضان والأعياد',
    description: 'السحور وليالي الوتر وزكاة الفطر وتهنئة العيد',
    importance: Importance.high,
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
        android: AndroidInitializationSettings('ic_notification'),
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
        _azkarChannel, _prayerChannel, _fridayChannel, _seasonChannel,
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

  /// إشعار فتح التطبيق وهو مغلق تماماً لا يصل إلى onDidReceive.
  static Future<void> openLaunchRoute() async {
    if (!supported) return;
    await init();
    final d = await _plugin.getNotificationAppLaunchDetails();
    if (d?.didNotificationLaunchApp ?? false) {
      openRoute(d!.notificationResponse?.payload);
    }
  }

  static void openRoute(String? route) {
    final nav = navigatorKey.currentState;
    if (nav == null || route == null || !route.startsWith('/')) return;
    nav.popUntil((r) => r.isFirst);
    if (!AppShell.select(route)) nav.pushNamed(route);
  }

  // ─── الأذونات ────────────────────────────────
  static Future<Map<String, bool>> getPermissionsStatus() async => {
        'notification': await Permission.notification.isGranted,
        'exactAlarm': await Permission.scheduleExactAlarm.isGranted,
        'battery': await Permission.ignoreBatteryOptimizations.isGranted,
      };

  static Future<void> requestPermissions() async {
    await Permission.notification.request();
    if (!await Permission.scheduleExactAlarm.isGranted) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  // ─── أدوات الجدولة ───────────────────────────
  static bool? _exact; // يُعاد فحصه في كل دفعة جدولة
  static Future<void> _last = Future.value();

  /// دفعات الجدولة تعمل واحدة تلو الأخرى، كي لا تُعيد دفعة قديمة ما ألغاه المستخدم للتو.
  static Future<void> _inTurn(Future<void> Function() job) {
    if (!supported) return Future.value();
    final run = _last.then((_) => job());
    _last = run.catchError((_) {}); // الخطأ يصل لصاحبه ولا يوقف ما بعده
    return run;
  }

  static NotificationDetails _details(
          AndroidNotificationChannel c, String body) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          c.id, c.name,
          channelDescription: c.description,
          importance: c.importance,
          priority: Priority.max,
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.public,
          color: kPetrol,
          icon: 'ic_notification',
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
    _exact ??= await _android?.canScheduleExactNotifications() ?? true;
    // بدون إذن التنبيه الدقيق ترفض أندرويد الجدولة؛ إشعار تقريبي أفضل من لا شيء
    await _plugin.zonedSchedule(
      id, title, body, at,
      _details(channel, body),
      androidScheduleMode: _exact!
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
  static Future<void> scheduleAzkar() => _inTurn(_scheduleAzkar);

  static Future<void> _scheduleAzkar() async {
    await init();
    _exact = null;
    final prefs = await SharedPreferences.getInstance();
    final now = tz.TZDateTime.now(tz.local);

    Future<void> daily(int id, String key, String title, String body,
        int defaultHour) async {
      if (!(prefs.getBool('notif_$key') ?? true)) return _plugin.cancel(id);
      await _schedule(
        id: id,
        title: title,
        body: body,
        at: nextTime(now, prefs.getInt('notif_${key}_hour') ?? defaultHour,
            prefs.getInt('notif_${key}_min') ?? 0),
        channel: _azkarChannel,
        route: '/azkar',
        repeat: DateTimeComponents.time,
      );
    }

    await daily(_morningId, 'morning', 'أذكار الصباح',
        'ابدأ يومك بذكر الله. دقائق قليلة تكفي.', 6);
    await daily(_eveningId, 'evening', 'أذكار المساء',
        'حان وقت أذكار المساء.', 18);
    await daily(_sleepId, 'sleep', 'أذكار النوم',
        'اختم يومك بذكر الله قبل أن تنام.', 22);

    if (!(prefs.getBool('notif_friday') ?? true)) {
      return _plugin.cancel(_fridayId);
    }
    await _schedule(
      id: _fridayId,
      title: 'جمعة مباركة',
      body: 'لا تنسَ سورة الكهف والإكثار من الصلاة على النبي ﷺ',
      at: nextTime(now, prefs.getInt('notif_friday_hour') ?? 8,
          prefs.getInt('notif_friday_min') ?? 0,
          weekday: DateTime.friday),
      channel: _fridayChannel,
      route: '/quran/18',
      repeat: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  // ─── الصلاة ورمضان والعيد ────────────────────
  static Future<void> saveOffset(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_offsetKey, minutes);
  }

  /// تجدول الأيام القادمة، كل يوم بمواقيته الفعلية، ومعها تنبيهات رمضان والعيد.
  /// لا تفعل شيئاً إذا لم يُحدَّد الموقع بعد.
  static Future<void> schedulePrayers() => _inTurn(_schedulePrayers);

  static Future<void> _schedulePrayers() async {
    final loc = await PrayerTimesService.savedLocation();
    if (loc == null) return;
    await init();
    _exact = null;
    final prefs = await SharedPreferences.getInstance();
    final offset = prefs.getInt(_offsetKey) ?? 0;
    final suhoorOn = prefs.getBool(suhoorKey) ?? true;
    final seasonOn = prefs.getBool(seasonKey) ?? true;
    final now = DateTime.now();
    final scheduled = <int>{};

    Future<void> add(int id, String title, String body, DateTime at,
        AndroidNotificationChannel channel, String route) async {
      if (!at.isAfter(now)) return;
      scheduled.add(id);
      await _schedule(
          id: id, title: title, body: body, channel: channel, route: route,
          at: tz.TZDateTime.from(at, tz.local));
    }

    for (var i = 0; i < _prayerDays; i++) {
      final date = DateTime(now.year, now.month, now.day + i);
      final p = PrayerTimesService.calculate(loc, date);
      final h = HijriService.of(date);
      final ramadan = h.month == 9;
      final base = _dayBase + i * 10;

      var k = 0;
      for (final MapEntry(key: name, value: time) in p.five.entries) {
        final id = base + k++;
        if (!(prefs.getBool(prayerKeys[name]!) ?? true)) continue;
        final iftar = ramadan && name == 'المغرب';
        await add(
          id,
          offset > 0
              ? (iftar ? 'اقترب وقت الإفطار' : 'اقتربت صلاة $name')
              : (iftar ? 'حان وقت الإفطار' : 'حان وقت صلاة $name'),
          offset > 0
              ? 'بقي ${countNoun(offset, 'دقيقة', 'دقيقتان', 'دقائق', 'دقيقة')} على أذان $name، الساعة ${formatTime(time)}'
              : iftar
                  ? 'ذهب الظمأ وابتلّت العروق وثبت الأجر إن شاء الله'
                  : 'أذان $name الآن، ${formatTime(time)}',
          time.subtract(Duration(minutes: offset)),
          _prayerChannel,
          iftar ? '/ramadan' : '/prayer-times',
        );
      }

      if (ramadan && suhoorOn) {
        await add(base + _suhoor, 'وقت السحور',
            'الفجر الساعة ${formatTime(p.fajr)}. تسحّروا فإن في السحور بركة.',
            p.fajr.subtract(const Duration(minutes: 45)),
            _seasonChannel, '/ramadan');
      }
      if (seasonOn) {
        if (ramadan && h.day >= 20 && h.day.isEven && h.day < 30) {
          await add(base + _evening, 'الليلة ليلة ${ar(h.day + 1)} من رمضان',
              'من ليالي الوتر، فتحرَّوا ليلة القدر.',
              p.isha.add(const Duration(minutes: 40)),
              _seasonChannel, '/ramadan');
        } else if (ramadan && h.day == 27) {
          await add(base + _evening, 'زكاة الفطر',
              'أخرجها قبل صلاة العيد عنك وعمّن تعول.',
              p.isha.add(const Duration(minutes: 40)),
              _seasonChannel, '/eid');
        } else if (h.month == 10 && h.day == 1) {
          await add(base + _eid, 'عيدكم مبارك',
              'تقبّل الله منا ومنكم. التكبيرات وبطاقات التهنئة بانتظارك.',
              p.fajr.add(const Duration(minutes: 30)),
              _seasonChannel, '/eid');
        }
      }
      if (i == _prayerDays - 1) {
        await add(base + _renew, 'جدّد تنبيهات الصلاة',
            'افتح دليلك لحظة لتستمر تنبيهات الأيام القادمة.',
            p.isha.add(const Duration(minutes: 10)),
            _prayerChannel, '/prayer-times');
      }
    }

    // احذف ما لم يعد مطلوباً، ومعه معرّفات الإصدار السابق (2010-2059)
    for (final r in await _plugin.pendingNotificationRequests()) {
      final old = r.id >= 2010 && r.id < 2060;
      final ours = r.id >= _dayBase && r.id < _dayBase + 200;
      if (old || (ours && !scheduled.contains(r.id))) {
        await _plugin.cancel(r.id);
      }
    }
  }

  /// عدد الإشعارات المجدولة فعلاً، لعرضه في الإعدادات.
  static Future<int> pendingCount() async {
    await init();
    return (await _plugin.pendingNotificationRequests()).length;
  }

  /// إشعار بعد عشر ثوانٍ عبر المسار نفسه الذي تسلكه الصلوات، ليتأكد المستخدم من جهازه.
  static Future<void> scheduleTest() async {
    await init();
    _exact = null;
    await _schedule(
      id: _testId,
      title: 'التنبيهات تعمل',
      body: 'هكذا سيصلك تنبيه الصلاة إن شاء الله.',
      at: tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10)),
      channel: _prayerChannel,
      route: '/prayer-times',
    );
  }
}

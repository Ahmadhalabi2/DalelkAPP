import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import '../data/azkar_data.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static int notificationOffsetMinutes = 0;

  // ─────────────────────────────────────────────
  // INIT
  // ─────────────────────────────────────────────
  static Future<void> init() async {
    // 1. تهيئة المناطق الزمنية
    try {
      tz.initializeTimeZones();
    } catch (_) {}

    // 2. تعيين التوقيت المحلي الصحيح
    _setLocalTimezone();

    // 3. تهيئة المكتبة
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (details) {
        debugPrint('Notification tapped: ${details.payload}');
      },
    );

    // 4. إنشاء channels
    await _createChannels();

    debugPrint('NotificationService ready');
  }

  static void _setLocalTimezone() {
    try {
      final offset = DateTime.now().timeZoneOffset;
      final h = offset.inHours;
      final m = offset.inMinutes.remainder(60).abs();

      String tz_name;
      if      (h ==  3 && m ==  0) tz_name = 'Asia/Riyadh';
      else if (h ==  3 && m == 30) tz_name = 'Asia/Tehran';
      else if (h ==  2 && m ==  0) tz_name = 'Africa/Cairo';
      else if (h ==  4 && m ==  0) tz_name = 'Asia/Dubai';
      else if (h ==  4 && m == 30) tz_name = 'Asia/Kabul';
      else if (h ==  5 && m ==  0) tz_name = 'Asia/Karachi';
      else if (h ==  5 && m == 30) tz_name = 'Asia/Kolkata';
      else if (h ==  5 && m == 45) tz_name = 'Asia/Kathmandu';
      else if (h ==  6 && m ==  0) tz_name = 'Asia/Dhaka';
      else if (h ==  6 && m == 30) tz_name = 'Asia/Yangon';
      else if (h ==  7 && m ==  0) tz_name = 'Asia/Bangkok';
      else if (h ==  8 && m ==  0) tz_name = 'Asia/Singapore';
      else if (h ==  9 && m ==  0) tz_name = 'Asia/Tokyo';
      else if (h == 10 && m ==  0) tz_name = 'Australia/Sydney';
      else if (h == -5 && m ==  0) tz_name = 'America/New_York';
      else if (h == -6 && m ==  0) tz_name = 'America/Chicago';
      else if (h == -7 && m ==  0) tz_name = 'America/Denver';
      else if (h == -8 && m ==  0) tz_name = 'America/Los_Angeles';
      else if (h == -3 && m ==  0) tz_name = 'America/Sao_Paulo';
      else if (h ==  1 && m ==  0) tz_name = 'Africa/Tunis';
      else if (h ==  0 && m ==  0) tz_name = 'UTC';
      else                          tz_name = 'UTC';

      try {
        tz.setLocalLocation(tz.getLocation(tz_name));
        debugPrint('Timezone: $tz_name');
        return;
      } catch (_) {}

      // fallback: ابحث في قاعدة البيانات عن أي منطقة بنفس الإزاحة
      for (final name in tz.timeZoneDatabase.locations.keys) {
        try {
          final loc = tz.getLocation(name);
          if (tz.TZDateTime.now(loc).timeZoneOffset == offset) {
            tz.setLocalLocation(loc);
            debugPrint('Timezone fallback: $name');
            return;
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Timezone error: $e');
    }
  }

  static Future<void> _createChannels() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    // الأذكار اليومية
    await android.createNotificationChannel(const AndroidNotificationChannel(
      'azkar_channel',
      'أذكار اليومية',
      description: 'إشعارات أذكار الصباح والمساء والنوم',
      importance: Importance.max,
      enableVibration: true,
      playSound: true,
      showBadge: true,
    ));

    // أوقات الصلاة
    await android.createNotificationChannel(const AndroidNotificationChannel(
      'prayer_channel',
      'مواقيت الصلاة',
      description: 'إشعارات أوقات الصلوات الخمس',
      importance: Importance.max,
      enableVibration: true,
      playSound: true,
      showBadge: true,
    ));

    // الجمعة
    await android.createNotificationChannel(const AndroidNotificationChannel(
      'friday_channel',
      'تذكير الجمعة',
      description: 'تذكير يوم الجمعة بقراءة سورة الكهف',
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    ));

    debugPrint('Notification channels created');
  }

  // ─────────────────────────────────────────────
  // PERMISSIONS
  // ─────────────────────────────────────────────

  /// حالة كل إذن مطلوب
  static Future<Map<String, bool>> getPermissionsStatus() async {
    final notif   = await Permission.notification.status;
    final alarm   = await Permission.scheduleExactAlarm.status;
    final battery = await Permission.ignoreBatteryOptimizations.status;

    return {
      'notification': notif.isGranted,
      'exactAlarm':   alarm.isGranted,
      'battery':      battery.isGranted,
    };
  }

  /// طلب الأذونات — مع فتح صفحة النظام للـ exact alarm
  static Future<bool> requestPermissions() async {
    // 1. إذن الإشعارات (Android 13+)
    final notifStatus = await Permission.notification.request();
    debugPrint('Notification: $notifStatus');

    // 2. إذن الساعة الدقيقة — يحتاج فتح صفحة النظام يدوياً على Android 12+
    final alarmStatus = await Permission.scheduleExactAlarm.status;
    if (!alarmStatus.isGranted) {
      // نفتح صفحة النظام مباشرة
      await Permission.scheduleExactAlarm.request();
      debugPrint('Exact alarm: requested (may need manual enable)');
    }

    // 3. إعفاء من تحسين البطارية
    final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
    if (!batteryStatus.isGranted) {
      await Permission.ignoreBatteryOptimizations.request();
      debugPrint('Battery optimization: requested');
    }

    // 4. AndroidPlugin مباشرة
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      await android.requestNotificationsPermission();
      await android.requestExactAlarmsPermission();
    }

    final result = await Permission.notification.status;
    return result.isGranted;
  }

  static Future<bool> hasPermissions() async {
    final n = await Permission.notification.status;
    return n.isGranted;
  }

  /// هل كل الأذونات الضرورية مُفعَّلة؟
  static Future<bool> hasAllCriticalPermissions() async {
    final notif  = await Permission.notification.status;
    final alarm  = await Permission.scheduleExactAlarm.status;
    return notif.isGranted && alarm.isGranted;
  }

  // ─────────────────────────────────────────────
  // OFFSET
  // ─────────────────────────────────────────────
  static Future<void> loadOffset() async {
    final prefs = await SharedPreferences.getInstance();
    notificationOffsetMinutes =
        prefs.getInt('prayer_notification_offset') ?? 0;
  }

  static Future<void> saveOffset(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('prayer_notification_offset', minutes);
    notificationOffsetMinutes = minutes;
  }

  // ─────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────
  static tz.TZDateTime _toLocal(DateTime dt) =>
      tz.TZDateTime.from(dt, tz.local);

  static tz.TZDateTime _nextTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (t.isBefore(now)) t = t.add(const Duration(days: 1));
    return t;
  }

  // ─────────────────────────────────────────────
  // AZKAR — إشعارات الأذكار اليومية
  // ─────────────────────────────────────────────
  static Future<bool> _scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        _nextTime(hour, minute),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'azkar_channel',
            'أذكار اليومية',
            channelDescription: 'إشعارات أذكار الصباح والمساء والنوم',
            importance: Importance.max,
            priority: Priority.max,
            enableVibration: true,
            playSound: true,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      debugPrint('Scheduled [$id] $title at $hour:${minute.toString().padLeft(2,'0')}');
      return true;
    } catch (e) {
      debugPrint('Schedule error [$id]: $e');
      return false;
    }
  }

  static Future<bool> scheduleMorningAzkar() async =>
      _scheduleDaily(
        id: 1001,
        title: '🌅 أذكار الصباح',
        body: getRandomAzkar(morningAzkar),
        hour: 6,
        minute: 0,
      );

  static Future<bool> scheduleEveningAzkar() async =>
      _scheduleDaily(
        id: 1002,
        title: '🌙 أذكار المساء',
        body: getRandomAzkar(eveningAzkar),
        hour: 18,
        minute: 0,
      );

  // ✅ إصلاح: كانت hour: 10 (صباحاً) — الصحيح hour: 22 (مساءً)
  static Future<bool> scheduleSleepAzkar() async =>
      _scheduleDaily(
        id: 1003,
        title: '💤 أذكار النوم',
        body: getRandomAzkar(sleepAzkar),
        hour: 22,
        minute: 0,
      );

  /// جدولة كل الأذكار — يقرأ الأوقات المخصصة من SharedPreferences
  static Future<void> scheduleAllAzkarNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await _plugin.cancel(1001);
    await _plugin.cancel(1002);
    await _plugin.cancel(1003);

    final mOn = prefs.getBool('notif_morning') ?? true;
    final eOn = prefs.getBool('notif_evening') ?? true;
    final sOn = prefs.getBool('notif_sleep')   ?? true;
    final fOn = prefs.getBool('notif_friday')  ?? true;

    if (mOn) await _scheduleDaily(id: 1001,
        title: '🌅 أذكار الصباح', body: getRandomAzkar(morningAzkar),
        hour:   prefs.getInt('notif_morning_hour') ?? 6,
        minute: prefs.getInt('notif_morning_min')  ?? 0);

    if (eOn) await _scheduleDaily(id: 1002,
        title: '🌙 أذكار المساء', body: getRandomAzkar(eveningAzkar),
        hour:   prefs.getInt('notif_evening_hour') ?? 18,
        minute: prefs.getInt('notif_evening_min')  ?? 0);

    if (sOn) await _scheduleDaily(id: 1003,
        title: '💤 أذكار النوم', body: getRandomAzkar(sleepAzkar),
        hour:   prefs.getInt('notif_sleep_hour') ?? 22,
        minute: prefs.getInt('notif_sleep_min')  ?? 0);

    if (fOn) await scheduleFridayCustom(
        hour:   prefs.getInt('notif_friday_hour') ?? 8,
        minute: prefs.getInt('notif_friday_min')  ?? 0);

    debugPrint('All azkar scheduled with user times');
  }

  /// تحديث الأذكار حسب إعدادات المستخدم — ✅ إصلاح: لا يُلغي إشعارات الصلاة
  static Future<void> enableAzkarNotifications({
    bool morning = true,
    bool evening = true,
    bool sleep   = true,
  }) async {
    // إلغاء فقط IDs الأذكار
    await _plugin.cancel(1001);
    await _plugin.cancel(1002);
    await _plugin.cancel(1003);

    if (morning) await scheduleMorningAzkar();
    if (evening) await scheduleEveningAzkar();
    if (sleep)   await scheduleSleepAzkar();

    debugPrint('Azkar updated: morning=$morning, evening=$evening, sleep=$sleep');
  }

  // ─────────────────────────────────────────────
  // AZKAR CUSTOM + FRIDAY CUSTOM
  // ─────────────────────────────────────────────

  /// جدولة يومية بوقت مخصص من المستخدم
  static Future<bool> scheduleDailyCustom({
    required int    id,
    required String title,
    required String body,
    required int    hour,
    required int    minute,
  }) => _scheduleDaily(id: id, title: title, body: body,
           hour: hour, minute: minute);

  /// جدولة تذكير الجمعة بوقت مخصص
  static Future<void> scheduleFridayCustom({
    required int hour,
    required int minute,
  }) async {
    try {
      await _plugin.cancel(2001);
      final now  = DateTime.now();
      final days = (5 - now.weekday + 7) % 7;
      final nextFriday = DateTime(
        now.year, now.month,
        now.day + (days == 0 ? 7 : days),
        hour, minute,
      );
      await _plugin.zonedSchedule(
        2001,
        '🌟 يوم الجمعة المبارك',
        'لا تنسَ قراءة سورة الكهف اليوم — والإكثار من الصلاة على النبي ﷺ',
        _toLocal(nextFriday),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'friday_channel', 'تذكير الجمعة',
            channelDescription: 'تذكير يوم الجمعة بقراءة سورة الكهف',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('Friday custom reminder → $nextFriday');
    } catch (e) {
      debugPrint('Friday custom error: $e');
    }
  }

  // ─────────────────────────────────────────────
  // PRAYER — إشعارات أوقات الصلاة (7 أيام)
  // ─────────────────────────────────────────────
  static int _prayerId(String name) {
    switch (name) {
      case 'الفجر':  return 201;
      case 'الظهر':  return 202;
      case 'العصر':  return 203;
      case 'المغرب': return 204;
      case 'العشاء': return 205;
      default: return name.hashCode.remainder(100000);
    }
  }

  static Future<void> schedulePrayerNotifications(
      Map<String, DateTime> times) async {
    debugPrint('Scheduling prayer notifications for 7 days…');
    try {
      // إلغاء IDs الصلاة القديمة فقط (2010–2059)
      for (int i = 2010; i <= 2059; i++) {
        await _plugin.cancel(i);
      }
      // إلغاء IDs القديمة التي كانت تُستخدم سابقاً
      for (int i = 201; i <= 205; i++) {
        await _plugin.cancel(i);
      }

      await loadOffset();
      final now = DateTime.now();

      for (final entry in times.entries) {
        final name     = entry.key;
        final base     = entry.value;
        final baseId   = _prayerId(name);

        for (int day = 0; day <= 6; day++) {
          var t = DateTime(now.year, now.month, now.day, base.hour, base.minute)
              .add(Duration(days: day))
              .subtract(Duration(minutes: notificationOffsetMinutes));

          if (t.isBefore(now.subtract(const Duration(minutes: 1)))) continue;

          final notifId = baseId * 10 + day;
          final offsetTxt = notificationOffsetMinutes > 0
              ? 'قبل $notificationOffsetMinutes دقيقة من'
              : 'حان الآن موعد';

          await _plugin.zonedSchedule(
            notifId,
            '🕌 حان وقت صلاة $name',
            'الله أكبر، الله أكبر.. $offsetTxt صلاة $name',
            _toLocal(t),
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'prayer_channel',
                'مواقيت الصلاة',
                channelDescription: 'إشعارات أوقات الصلوات الخمس',
                importance: Importance.max,
                priority: Priority.max,
                playSound: true,
                enableVibration: true,
                icon: '@mipmap/ic_launcher',
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
        debugPrint('Prayer [$name] scheduled for 7 days');
      }
    } catch (e) {
      debugPrint('Prayer schedule error: $e');
    }
  }

  // ─────────────────────────────────────────────
  // FRIDAY — تنبيه الجمعة الأسبوعي
  // ─────────────────────────────────────────────
  static Future<void> scheduleNextFridayReminder() async {
    try {
      await _plugin.cancel(2001);
      final now = DateTime.now();
      final days = (5 - now.weekday + 7) % 7;
      final nextFriday = DateTime(
        now.year, now.month,
        now.day + (days == 0 ? 7 : days),
        8, 0,
      );

      await _plugin.zonedSchedule(
        2001,
        '🌟 يوم الجمعة المبارك',
        'لا تنسَ قراءة سورة الكهف اليوم — والإكثار من الصلاة على النبي ﷺ',
        _toLocal(nextFriday),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'friday_channel',
            'تذكير الجمعة',
            channelDescription: 'تذكير يوم الجمعة بقراءة سورة الكهف',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('Friday reminder → $nextFriday');
    } catch (e) {
      debugPrint('Friday reminder error: $e');
    }
  }

  // ─────────────────────────────────────────────
  // CACHE — حفظ واسترجاع مواقيت الصلاة
  // ─────────────────────────────────────────────
  static String _toEn(String ar) {
    switch (ar) {
      case 'الفجر':  return 'Fajr';
      case 'الشروق': return 'Sunrise';
      case 'الظهر':  return 'Dhuhr';
      case 'العصر':  return 'Asr';
      case 'المغرب': return 'Maghrib';
      case 'العشاء': return 'Isha';
      default: return ar;
    }
  }

  static Future<void> cachePrayerTimes(Map<String, String> raw) async {
    final prefs = await SharedPreferences.getInstance();
    final converted = raw.map((k, v) => MapEntry(_toEn(k), v));
    await prefs.setString('cached_prayer_times', jsonEncode(converted));
  }

  static Future<Map<String, String>?> getCachedPrayerTimes() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString('cached_prayer_times');
    if (s == null) return null;
    final decoded = jsonDecode(s) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, v.toString()));
  }

  static DateTime _parseTime(String t, DateTime date) {
    try {
      final p = t.split(':');
      return DateTime(
          date.year, date.month, date.day,
          int.parse(p[0]), int.parse(p[1]));
    } catch (_) {
      return date;
    }
  }

  static Future<void> scheduleCachedPrayerNotifications() async {
    final cached = await getCachedPrayerTimes();
    if (cached == null || cached.isEmpty) {
      debugPrint('No cached prayer times');
      return;
    }
    final now = DateTime.now();
    final map = <String, DateTime>{};
    if (cached['Fajr']?.isNotEmpty    == true) map['الفجر']   = _parseTime(cached['Fajr']!,    now);
    if (cached['Dhuhr']?.isNotEmpty   == true) map['الظهر']   = _parseTime(cached['Dhuhr']!,   now);
    if (cached['Asr']?.isNotEmpty     == true) map['العصر']   = _parseTime(cached['Asr']!,     now);
    if (cached['Maghrib']?.isNotEmpty == true) map['المغرب']  = _parseTime(cached['Maghrib']!, now);
    if (cached['Isha']?.isNotEmpty    == true) map['العشاء']  = _parseTime(cached['Isha']!,    now);
    if (map.isNotEmpty) await schedulePrayerNotifications(map);
  }

  // ─────────────────────────────────────────────
  // CANCEL
  // ─────────────────────────────────────────────
  static Future<void> cancelNotification(int id) async =>
      await _plugin.cancel(id);

  static Future<void> cancelAllNotifications() async =>
      await _plugin.cancelAll();

  static Future<List<PendingNotificationRequest>>
      getPendingNotifications() async =>
          await _plugin.pendingNotificationRequests();
}

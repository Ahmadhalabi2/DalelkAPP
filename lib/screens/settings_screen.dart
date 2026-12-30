import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/theme_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

const _kPrimary = Color(0xFF1b4332);
const _kAccent  = Color(0xFFC5A059);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {

  // ─── حجم الخط ───
  double _fontSize = 20.0;

  // ─── أذكار الصباح ───
  bool      _morningEnabled = true;
  TimeOfDay _morningTime    = const TimeOfDay(hour: 6,  minute: 0);

  // ─── أذكار المساء ───
  bool      _eveningEnabled = true;
  TimeOfDay _eveningTime    = const TimeOfDay(hour: 18, minute: 0);

  // ─── أذكار النوم ───
  bool      _sleepEnabled   = true;
  TimeOfDay _sleepTime      = const TimeOfDay(hour: 22, minute: 0);

  // ─── تذكير الجمعة ───
  bool      _fridayEnabled  = true;
  TimeOfDay _fridayTime     = const TimeOfDay(hour: 8,  minute: 0);

  // ─── offset الصلاة ───
  int _prayerOffset = 0;

  // ─── أذونات ───
  bool _notifGranted   = false;
  bool _alarmGranted   = false;
  bool _batteryGranted = false;
  bool _permLoading    = false;

  // ─── مفاتيح SharedPreferences ───
  static const _fontKey          = 'quran_font_size';
  static const _morningOnKey     = 'notif_morning';
  static const _morningHourKey   = 'notif_morning_hour';
  static const _morningMinKey    = 'notif_morning_min';
  static const _eveningOnKey     = 'notif_evening';
  static const _eveningHourKey   = 'notif_evening_hour';
  static const _eveningMinKey    = 'notif_evening_min';
  static const _sleepOnKey       = 'notif_sleep';
  static const _sleepHourKey     = 'notif_sleep_hour';
  static const _sleepMinKey      = 'notif_sleep_min';
  static const _fridayOnKey      = 'notif_friday';
  static const _fridayHourKey    = 'notif_friday_hour';
  static const _fridayMinKey     = 'notif_friday_min';

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ─────────────────────────────────────────────
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final perms = await NotificationService.getPermissionsStatus();
    setState(() {
      _fontSize = prefs.getDouble(_fontKey) ?? 20.0;

      _morningEnabled = prefs.getBool(_morningOnKey) ?? true;
      _morningTime    = TimeOfDay(
        hour:   prefs.getInt(_morningHourKey) ?? 6,
        minute: prefs.getInt(_morningMinKey)  ?? 0,
      );

      _eveningEnabled = prefs.getBool(_eveningOnKey) ?? true;
      _eveningTime    = TimeOfDay(
        hour:   prefs.getInt(_eveningHourKey) ?? 18,
        minute: prefs.getInt(_eveningMinKey)  ?? 0,
      );

      _sleepEnabled = prefs.getBool(_sleepOnKey) ?? true;
      _sleepTime    = TimeOfDay(
        hour:   prefs.getInt(_sleepHourKey) ?? 22,
        minute: prefs.getInt(_sleepMinKey)  ?? 0,
      );

      _fridayEnabled = prefs.getBool(_fridayOnKey) ?? true;
      _fridayTime    = TimeOfDay(
        hour:   prefs.getInt(_fridayHourKey) ?? 8,
        minute: prefs.getInt(_fridayMinKey)  ?? 0,
      );

      _prayerOffset  = prefs.getInt('prayer_notification_offset') ?? 0;

      _notifGranted   = perms['notification'] ?? false;
      _alarmGranted   = perms['exactAlarm']   ?? false;
      _batteryGranted = perms['battery']      ?? false;
    });
  }

  Future<void> _refreshPermissions() async {
    final perms = await NotificationService.getPermissionsStatus();
    if (!mounted) return;
    setState(() {
      _notifGranted   = perms['notification'] ?? false;
      _alarmGranted   = perms['exactAlarm']   ?? false;
      _batteryGranted = perms['battery']      ?? false;
    });
  }

  // ─── حفظ الكل وإعادة الجدولة ───
  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();

    // حفظ حالة الأذكار والأوقات
    await prefs.setBool(_morningOnKey,   _morningEnabled);
    await prefs.setInt (_morningHourKey, _morningTime.hour);
    await prefs.setInt (_morningMinKey,  _morningTime.minute);

    await prefs.setBool(_eveningOnKey,   _eveningEnabled);
    await prefs.setInt (_eveningHourKey, _eveningTime.hour);
    await prefs.setInt (_eveningMinKey,  _eveningTime.minute);

    await prefs.setBool(_sleepOnKey,   _sleepEnabled);
    await prefs.setInt (_sleepHourKey, _sleepTime.hour);
    await prefs.setInt (_sleepMinKey,  _sleepTime.minute);

    await prefs.setBool(_fridayOnKey,   _fridayEnabled);
    await prefs.setInt (_fridayHourKey, _fridayTime.hour);
    await prefs.setInt (_fridayMinKey,  _fridayTime.minute);

    // إلغاء IDs الأذكار الحالية
    await NotificationService.cancelNotification(1001);
    await NotificationService.cancelNotification(1002);
    await NotificationService.cancelNotification(1003);
    await NotificationService.cancelNotification(2001);

    // جدولة الأذكار بالأوقات الجديدة
    if (_morningEnabled) {
      await NotificationService.scheduleDailyCustom(
        id: 1001,
        title: '🌅 أذكار الصباح',
        body: 'حان وقت أذكار الصباح',
        hour: _morningTime.hour,
        minute: _morningTime.minute,
      );
    }
    if (_eveningEnabled) {
      await NotificationService.scheduleDailyCustom(
        id: 1002,
        title: '🌙 أذكار المساء',
        body: 'حان وقت أذكار المساء',
        hour: _eveningTime.hour,
        minute: _eveningTime.minute,
      );
    }
    if (_sleepEnabled) {
      await NotificationService.scheduleDailyCustom(
        id: 1003,
        title: '💤 أذكار النوم',
        body: 'حان وقت أذكار النوم',
        hour: _sleepTime.hour,
        minute: _sleepTime.minute,
      );
    }
    if (_fridayEnabled) {
      await NotificationService.scheduleFridayCustom(
        hour: _fridayTime.hour,
        minute: _fridayTime.minute,
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Row(children: [
          Icon(Icons.check_circle, color: Colors.white, size: 18),
          SizedBox(width: 8),
          Text('تم حفظ الإعدادات وجدولة الإشعارات ✓'),
        ]),
        backgroundColor: _kPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));
    }
  }

  Future<void> _savePrayerOffset(int minutes) async {
    await NotificationService.saveOffset(minutes);
    setState(() => _prayerOffset = minutes);
    await NotificationService.scheduleCachedPrayerNotifications();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(minutes == 0
            ? 'سيتم التنبيه عند وقت الأذان'
            : 'سيتم التنبيه قبل الصلاة بـ $minutes دقيقة'),
        backgroundColor: _kPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));
    }
  }

  // ─── Time Picker ───
  Future<void> _pickTime({
    required TimeOfDay initial,
    required ValueChanged<TimeOfDay> onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
    if (picked != null) onPicked(picked);
  }

  // ─── أذونات ───
  Future<void> _requestPermissions() async {
    setState(() => _permLoading = true);
    await Permission.notification.request();
    await Permission.scheduleExactAlarm.request();
    final alarm = await Permission.scheduleExactAlarm.status;
    final notif = await Permission.notification.status;
    if (!alarm.isGranted || !notif.isGranted) await openAppSettings();
    await _refreshPermissions();
    setState(() => _permLoading = false);
  }

  Future<void> _openBatterySettings() async {
    await Permission.ignoreBatteryOptimizations.request();
    await _refreshPermissions();
  }

  Future<void> _openNotifSettings() async {
    await openAppSettings();
    await _refreshPermissions();
  }

  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark       = Theme.of(context).brightness == Brightness.dark;
    final themeService = context.watch<ThemeService>();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0e0e0e) : const Color(0xFFF3F0EB),
      appBar: AppBar(
        title: const Text('الإعدادات',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 20,
                fontWeight: FontWeight.bold, color: Colors.white,
                shadows: [Shadow(color: Colors.black26, blurRadius: 8)])),
        centerTitle: true,
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        leading: Builder(builder: (ctx) => IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.menu_rounded, color: Colors.white, size: 19),
          ),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        )),
      ),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          // ── أذونات ──
          _buildPermsDiag(isDark),
          const SizedBox(height: 16),

          // ── مظهر ──
          _sectionTitle('المظهر', Icons.palette_outlined, isDark),
          _card(isDark: isDark, child: SwitchListTile(
            title: const Text('الوضع الليلي',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(isDark ? 'مفعّل' : 'معطّل',
                style: const TextStyle(fontSize: 12)),
            secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode,
                color: _kAccent),
            value: themeService.isDark,
            activeColor: _kPrimary,
            onChanged: (_) => themeService.toggle(),
          )),
          const SizedBox(height: 16),

          // ── خط القرآن ──
          _sectionTitle('القرآن الكريم', Icons.menu_book_outlined, isDark),
          _card(isDark: isDark, child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('حجم خط القرآن',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: _kPrimary,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text('${_fontSize.toInt()}',
                      style: const TextStyle(color: Colors.white,
                          fontWeight: FontWeight.bold)),
                ),
              ]),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1a1a1a) : const Color(0xFFFFFDF5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _kAccent.withOpacity(0.3)),
                ),
                child: Text('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
                    style: TextStyle(fontFamily: 'Uthmanic', fontSize: _fontSize,
                        color: isDark ? Colors.white : const Color(0xFF1a1a2e)),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl),
              ),
              Slider(
                value: _fontSize, min: 14, max: 32, divisions: 9,
                activeColor: _kPrimary,
                label: _fontSize.toInt().toString(),
                onChanged: (v) {
                  setState(() => _fontSize = v);
                  SharedPreferences.getInstance()
                      .then((p) => p.setDouble(_fontKey, v));
                },
              ),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('صغير', style: TextStyle(fontSize: 11,
                    color: isDark ? Colors.grey[400] : Colors.grey[600])),
                Text('كبير',  style: TextStyle(fontSize: 11,
                    color: isDark ? Colors.grey[400] : Colors.grey[600])),
              ]),
            ]),
          )),
          const SizedBox(height: 16),

          // ── إشعارات الأذكار ──
          _sectionTitle('إشعارات الأذكار', Icons.notifications_outlined, isDark),
          _card(isDark: isDark, child: Column(children: [
            _notifTimeTile(
              icon:     Icons.wb_sunny_outlined,
              title:    'أذكار الصباح',
              enabled:  _morningEnabled,
              time:     _morningTime,
              isDark:   isDark,
              onToggle: (v) => setState(() => _morningEnabled = v),
              onTimeTap: () => _pickTime(
                initial: _morningTime,
                onPicked: (t) => setState(() => _morningTime = t),
              ),
            ),
            _divider(isDark),
            _notifTimeTile(
              icon:     Icons.nightlight_outlined,
              title:    'أذكار المساء',
              enabled:  _eveningEnabled,
              time:     _eveningTime,
              isDark:   isDark,
              onToggle: (v) => setState(() => _eveningEnabled = v),
              onTimeTap: () => _pickTime(
                initial: _eveningTime,
                onPicked: (t) => setState(() => _eveningTime = t),
              ),
            ),
            _divider(isDark),
            _notifTimeTile(
              icon:     Icons.bedtime_outlined,
              title:    'أذكار النوم',
              enabled:  _sleepEnabled,
              time:     _sleepTime,
              isDark:   isDark,
              onToggle: (v) => setState(() => _sleepEnabled = v),
              onTimeTap: () => _pickTime(
                initial: _sleepTime,
                onPicked: (t) => setState(() => _sleepTime = t),
              ),
            ),
            _divider(isDark),
            _notifTimeTile(
              icon:     Icons.star_outline_rounded,
              title:    'تذكير الجمعة',
              enabled:  _fridayEnabled,
              time:     _fridayTime,
              isDark:   isDark,
              onToggle: (v) => setState(() => _fridayEnabled = v),
              onTimeTap: () => _pickTime(
                initial: _fridayTime,
                onPicked: (t) => setState(() => _fridayTime = t),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                onPressed: _saveAll,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('حفظ وتطبيق'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ])),
          const SizedBox(height: 16),

          // ── إشعارات الصلاة ──
          _sectionTitle('إشعارات الصلاة', Icons.access_time_outlined, isDark),
          _card(isDark: isDark, child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('التنبيه قبل الصلاة بـ',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: [0, 5, 10, 15, 20, 30].map((min) {
                  final isActive = _prayerOffset == min;
                  return GestureDetector(
                    onTap: () => _savePrayerOffset(min),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 9),
                      decoration: BoxDecoration(
                        color: isActive
                            ? _kPrimary
                            : isDark ? Colors.grey[800] : Colors.grey[200],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        min == 0 ? 'عند الأذان' : '$min دقيقة',
                        style: TextStyle(
                          color: isActive
                              ? Colors.white
                              : isDark ? Colors.grey[300] : Colors.black87,
                          fontSize: 13,
                          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ]),
          )),
          const SizedBox(height: 30),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: -1),
    );
  }

  // ─────────────────────────────────────────────
  // Widgets مساعدة
  // ─────────────────────────────────────────────

  /// صف إشعار مع مفتاح تفعيل + زر الوقت
  Widget _notifTimeTile({
    required IconData    icon,
    required String      title,
    required bool        enabled,
    required TimeOfDay   time,
    required bool        isDark,
    required ValueChanged<bool> onToggle,
    required VoidCallback onTimeTap,
  }) {
    final timeStr = _fmtTime(time);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(children: [
        Icon(icon, color: _kAccent, size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 2),
            // زر اختيار الوقت
            GestureDetector(
              onTap: enabled ? onTimeTap : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: enabled
                      ? _kPrimary.withOpacity(isDark ? 0.3 : 0.08)
                      : Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: enabled
                        ? _kPrimary.withOpacity(0.3)
                        : Colors.grey.withOpacity(0.2),
                  ),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.access_time_rounded,
                      size: 13,
                      color: enabled ? _kPrimary : Colors.grey),
                  const SizedBox(width: 5),
                  Text(timeStr,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: enabled ? _kPrimary : Colors.grey)),
                  if (enabled) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.edit_rounded,
                        size: 11, color: _kPrimary.withOpacity(0.6)),
                  ],
                ]),
              ),
            ),
          ]),
        ),
        Switch(
          value: enabled,
          activeColor: _kPrimary,
          onChanged: onToggle,
        ),
      ]),
    );
  }

  String _fmtTime(TimeOfDay t) {
    final h  = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m  = t.minute.toString().padLeft(2, '0');
    final pm = t.period == DayPeriod.am ? 'ص' : 'م';
    return '$h:$m $pm';
  }

  Widget _buildPermsDiag(bool isDark) {
    final allGood = _notifGranted && _alarmGranted;
    return _card(
      isDark: isDark,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(
              allGood ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
              color: allGood ? Colors.green : Colors.orange,
              size: 22,
            ),
            const SizedBox(width: 10),
            Text(
              allGood ? 'الإشعارات جاهزة ✓' : 'تحقق من الأذونات',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: allGood ? Colors.green : Colors.orange),
            ),
            const Spacer(),
            if (_permLoading)
              const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _kPrimary))
            else
              GestureDetector(
                onTap: _refreshPermissions,
                child: const Icon(Icons.refresh_rounded, size: 20, color: _kPrimary),
              ),
          ]),
          const SizedBox(height: 12),
          _permRow('إشعارات التطبيق', 'مطلوب لاستقبال أي إشعار',
              _notifGranted, _openNotifSettings, false, isDark),
          const SizedBox(height: 8),
          _permRow('التنبيهات الدقيقة', 'مطلوب لإشعارات الصلاة في الوقت الصحيح',
              _alarmGranted, _requestPermissions, false, isDark),
          const SizedBox(height: 8),
          _permRow('إعفاء من توفير البطارية',
              'مُنصح به — يمنع الجهاز من إيقاف الإشعارات',
              _batteryGranted, _openBatterySettings, true, isDark),
          if (!allGood) ...[
            const SizedBox(height: 12),
            const Text(
              '⚠️  اضغط "تفعيل" بجانب "التنبيهات الدقيقة" ثم أعِد فتح التطبيق.',
              style: TextStyle(fontSize: 12, color: Colors.orange, height: 1.6),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _permRow(String label, String desc, bool granted,
      VoidCallback onFix, bool optional, bool isDark) {
    final c = granted ? Colors.green : optional ? Colors.grey : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: granted
            ? Colors.green.withOpacity(0.06)
            : optional ? Colors.grey.withOpacity(0.06) : Colors.red.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withOpacity(0.25)),
      ),
      child: Row(children: [
        Icon(granted ? Icons.check_circle_outline : Icons.radio_button_unchecked,
            color: c, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
              color: isDark ? Colors.white : Colors.black87)),
          Text(desc,  style: TextStyle(fontSize: 11,
              color: isDark ? Colors.grey[400] : Colors.grey[600])),
        ])),
        if (!granted)
          GestureDetector(
            onTap: onFix,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                  color: optional ? Colors.grey : _kPrimary,
                  borderRadius: BorderRadius.circular(10)),
              child: const Text('تفعيل',
                  style: TextStyle(color: Colors.white,
                      fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
      ]),
    );
  }

  Widget _sectionTitle(String title, IconData icon, bool isDark) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Icon(icon, size: 18, color: _kAccent),
          const SizedBox(width: 8),
          Text(title, style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
              letterSpacing: 0.5)),
        ]),
      );

  Widget _card({required Widget child, required bool isDark}) =>
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.055),
              blurRadius: 12, offset: const Offset(0, 3))],
        ),
        child: child,
      );

  Widget _divider(bool isDark) => Divider(
      height: 1,
      color: isDark ? Colors.grey[700] : Colors.grey[200],
      indent: 16, endIndent: 16);
}

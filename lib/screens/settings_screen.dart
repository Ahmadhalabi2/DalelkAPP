import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../services/adhan_sound.dart';
import '../services/backup.dart';
import '../services/hijri_service.dart';
import '../services/khatma_plan.dart';
import '../services/notification_service.dart';
import '../services/prayer_state.dart';
import '../services/theme_service.dart';
import '../widgets/kit.dart';
import 'city_picker.dart';
import 'reader_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  /// (المفتاح، العنوان، الساعة الافتراضية)
  static const _reminders = [
    ('morning', 'أذكار الصباح', 6),
    ('evening', 'أذكار المساء', 18),
    ('sleep', 'أذكار النوم', 22),
    ('friday', 'سورة الكهف يوم الجمعة', 8),
  ];
  final _preview = AdhanPreview();
  bool _listening = false;
  SharedPreferences? _prefs;
  Map<String, bool> _permissions = const {};
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _preview.dispose();
    super.dispose();
  }

  /// بعد العودة من إعدادات النظام.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _prefs = prefs);
    if (!NotificationService.supported) return;
    try {
      final permissions = await NotificationService.getPermissionsStatus();
      final pending = await NotificationService.pendingCount();
      if (!mounted) return;
      setState(() {
        _permissions = permissions;
        _pending = pending;
      });
    } catch (e) {
      debugPrint('Notification status failed: $e');
    }
  }

  Future<void> _apply(Future<void> Function() schedule) async {
    setState(() {});
    try {
      await schedule();
    } catch (e) {
      debugPrint('Schedule failed: $e');
      if (mounted) showMessage(context, 'حُفظ الإعداد، لكن تعذّرت جدولة التنبيه');
    }
    await _load();
  }

  Future<void> _setBool(String key, bool v, Future<void> Function() schedule) async {
    await _prefs!.setBool(key, v);
    await _apply(schedule);
  }

  Future<void> _pickTime(String key, int hour, int minute) async {
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: hour, minute: minute));
    if (t == null) return;
    await _prefs!.setInt('notif_${key}_hour', t.hour);
    await _prefs!.setInt('notif_${key}_min', t.minute);
    await _apply(NotificationService.scheduleAzkar);
  }

  Future<void> _enable() async {
    await NotificationService.requestPermissions();
    final s = await NotificationService.getPermissionsStatus();
    if (!s['notification']!) await openAppSettings();
    await _apply(() async {
      await NotificationService.scheduleAzkar();
      await NotificationService.schedulePrayers();
    });
  }

  Future<void> _test() async {
    try {
      await NotificationService.scheduleTest();
      if (mounted) {
        showMessage(context, 'سيصلك تنبيه بعد ١٠ ثوانٍ. أغلق الشاشة وانتظره.');
      }
    } catch (e) {
      debugPrint('Test failed: $e');
      if (mounted) showMessage(context, 'تعذّر إرسال التنبيه التجريبي');
    }
  }

  Future<void> _setSound(AdhanSound sound) async {
    await _preview.stop();
    await sound.save();
    await _apply(NotificationService.schedulePrayers);
  }

  Future<void> _listen(String file) async {
    if (_listening) return _preview.stop();
    setState(() => _listening = true);
    try {
      await _preview.play(file);
    } catch (e) {
      debugPrint('Adhan preview failed: $e');
      if (mounted) showMessage(context, 'تعذّر تشغيل الصوت');
    }
    if (mounted) setState(() => _listening = false);
  }

  Widget _adhanSection(SharedPreferences prefs, int offset) {
    final p = context.palette;
    final sound = AdhanSound.read(prefs);
    final file = sound.fileFor('الظهر');
    Widget listen(String label, String file) => TextButton.icon(
        onPressed: () => _listen(file),
        icon: Icon(_listening ? Icons.stop_rounded : Icons.play_arrow_rounded),
        label: Text(_listening ? 'إيقاف' : label));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('صوت التنبيه', style: TextStyle(fontSize: 15.5, color: p.ink)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final m in AdhanMode.values)
            ChoiceChip(
                label: Text(m.label),
                showCheckmark: false,
                selected: sound.mode == m,
                onSelected: (_) => _setSound(AdhanSound(m, sound.voice))),
        ]),
        if (file != null) ...[
          const SizedBox(height: 10),
          Text('المؤذن', style: TextStyle(fontSize: 15.5, color: p.ink)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final v in AdhanVoice.values)
              ChoiceChip(
                  label: Text(v.label),
                  showCheckmark: false,
                  selected: sound.voice == v,
                  onSelected: (_) => _setSound(AdhanSound(sound.mode, v))),
          ]),
          Wrap(spacing: 8, children: [
            listen('استمع', file),
            if (sound.mode == AdhanMode.full && !_listening)
              listen('أذان الفجر', sound.fileFor('الفجر')!),
          ]),
          Text(
              offset > 0
                  ? 'اخترت التنبيه قبل الأذان، فسيصل بنغمة الهاتف. ليعمل هذا الصوت اختر «عند الأذان».'
                  : 'يتبع وضع هاتفك: لا يُسمع في الصامت أو الاهتزاز.',
              style: TextStyle(fontSize: 13, height: 1.6, color: p.muted)),
        ],
      ]),
    );
  }

  Future<void> _saveBackup() async {
    try {
      if (await Backup.save() && mounted) {
        showMessage(context, 'حُفظت النسخة. انقلها إلى هاتفك الجديد.');
      }
    } catch (e) {
      debugPrint('Backup failed: $e');
      if (mounted) showMessage(context, 'تعذّر حفظ الملف');
    }
  }

  Future<void> _restoreBackup() async {
    try {
      final text = await Backup.pick();
      if (text == null || !mounted) return;
      if (!await confirm(context,
          title: 'استعادة النسخة',
          body: 'تحلّ محل كل ما هو محفوظ الآن على هذا الهاتف: العلامة والختمة والمسبحة والإعدادات.',
          action: 'استعد')) {
        return;
      }
      await Backup.restore(text);
      await startApp();
    } on BackupInvalid {
      if (mounted) showMessage(context, 'هذا الملف ليس نسخة من دليلك');
    } catch (e) {
      debugPrint('Restore failed: $e');
      if (mounted) showMessage(context, 'تعذّرت قراءة الملف');
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _prefs;
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: prefs == null
          ? const SizedBox.shrink()
          : ListView(padding: kPagePadding, children: _items(context, prefs)),
    );
  }

  List<Widget> _items(BuildContext context, SharedPreferences prefs) {
    final p = context.palette;
    final prayer = context.watch<PrayerState>();
    final theme = context.watch<ThemeService>();
    final granted = _permissions['notification'] ?? true;
    final exact = _permissions['exactAlarm'] ?? true;
    final battery = _permissions['battery'] ?? true;
    final offset = prefs.getInt('prayer_notification_offset') ?? 0;
    final next = prayer.next;

    return [
      const SectionTitle('التنبيهات'),
      if (!NotificationService.supported)
        const AppCard(
            child: Text('هذه نسخة المتصفح للتجربة. التنبيهات تعمل في تطبيق أندرويد.',
                style: TextStyle(height: 1.7)))
      else
      TileGroup(children: [
        if (!granted)
          RowTile(
              icon: Icons.notifications_off_outlined,
              title: 'التنبيهات مغلقة',
              subtitle: 'لن يصلك وقت الصلاة. اضغط لتفعيلها.',
              onTap: _enable)
        else
          RowTile(
            icon: Icons.notifications_active_outlined,
            title: next == null
                ? 'حدّد مدينتك لتبدأ تنبيهات الصلاة'
                : 'التالي: ${next.key} ${formatTime(next.value)}',
            subtitle: _pending == 0
                ? 'لا شيء مجدول بعد'
                : 'مجدول على جهازك الآن: ${countNoun(_pending, 'تنبيه', 'تنبيهان', 'تنبيهات', 'تنبيهاً')}',
            onTap: next == null ? () => pickCity(context) : null,
          ),
        if (granted && !exact)
          RowTile(
              icon: Icons.alarm_off_outlined,
              title: 'التوقيت الدقيق غير مسموح',
              subtitle: 'قد يتأخر التنبيه دقائق. اضغط للسماح به.',
              onTap: _enable),
        if (granted && !battery)
          RowTile(
              icon: Icons.battery_alert_outlined,
              title: 'توفير البطارية قد يؤخّر التنبيهات',
              subtitle: 'مهم على شاومي وهواوي وأوبو. اضغط لاستثناء دليلك.',
              onTap: () async {
                await Permission.ignoreBatteryOptimizations.request();
                await _load();
              }),
        RowTile(
            icon: Icons.send_outlined,
            title: 'جرّب تنبيهاً الآن',
            subtitle: 'يصلك بعد عشر ثوانٍ',
            onTap: _test),
      ]),
      const SectionTitle('الصلاة'),
      TileGroup(children: [
        RowTile(
            icon: Icons.place_outlined,
            title: 'المدينة',
            subtitle: prayer.location == null
                ? 'غير محددة'
                : prayer.location!.city.isEmpty
                    ? 'موقعي الحالي'
                    : prayer.location!.city,
            onTap: () async {
              await pickCity(context);
              await _load();
            }),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('موعد التنبيه', style: TextStyle(fontSize: 15.5, color: p.ink)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final m in const [0, 5, 10, 15, 30])
                ChoiceChip(
                  label: Text(m == 0 ? 'عند الأذان' : 'قبل ${ar(m)} د'),
                  showCheckmark: false,
                  selected: offset == m,
                  onSelected: (_) async {
                    await NotificationService.saveOffset(m);
                    await _apply(NotificationService.schedulePrayers);
                  },
                ),
            ]),
          ]),
        ),
        if (AdhanSound.supported) _adhanSection(prefs, offset),
        SwitchListTile(
          title: const Text('السحور في رمضان'),
          subtitle: Text('قبل الفجر بـ${ar(45)} دقيقة',
              style: TextStyle(fontSize: 13, color: p.muted)),
          value: prefs.getBool(NotificationService.suhoorKey) ?? true,
          onChanged: (v) => _setBool(NotificationService.suhoorKey, v,
              NotificationService.schedulePrayers),
        ),
        SwitchListTile(
          title: const Text('ليالي الوتر والعيد'),
          value: prefs.getBool(NotificationService.seasonKey) ?? true,
          onChanged: (v) => _setBool(NotificationService.seasonKey, v,
              NotificationService.schedulePrayers),
        ),
      ]),
      const SectionTitle('الأذكار والورد'),
      TileGroup(children: [
        for (final (key, title, defaultHour) in [
          if (KhatmaPlan.current.value != null)
            ('khatma', 'ورد الختمة', KhatmaPlan.defaultHour),
          ..._reminders,
        ])
          () {
            final on = prefs.getBool('notif_$key') ?? true;
            final h = prefs.getInt('notif_${key}_hour') ?? defaultHour;
            final m = prefs.getInt('notif_${key}_min') ?? 0;
            return ListTile(
              title: Text(title, style: const TextStyle(fontSize: 15.5)),
              subtitle: Text(formatHm(h, m),
                  style: TextStyle(color: on ? p.primary : p.muted)),
              onTap: on ? () => _pickTime(key, h, m) : null,
              trailing: Switch(
                  value: on,
                  onChanged: (v) => _setBool(
                      'notif_$key', v, NotificationService.scheduleAzkar)),
            );
          }(),
      ]),
      const SectionTitle('المظهر'),
      SegmentedButton<ThemeMode>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: ThemeMode.system, label: Text('تلقائي')),
          ButtonSegment(value: ThemeMode.light, label: Text('نهاري')),
          ButtonSegment(value: ThemeMode.dark, label: Text('ليلي')),
        ],
        selected: {theme.themeMode},
        onSelectionChanged: (s) => theme.setMode(s.first),
      ),
      const SizedBox(height: 12),
      TileGroup(children: [
        RowTile(
            icon: Icons.text_fields_rounded,
            title: 'خط المصحف ولون صفحته',
            onTap: () => showModalBottomSheet<void>(
                context: context, builder: (_) => const ReaderOptions())),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 6, 6),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('التاريخ الهجري', style: TextStyle(fontSize: 15.5)),
                    Text('${HijriService.of(prayer.now)}',
                        style: TextStyle(fontSize: 13, color: p.muted)),
                  ]),
            ),
            IconButton(
                tooltip: 'يوم أقل',
                onPressed: HijriService.offset <= -2 ? null : () => _shiftHijri(-1),
                icon: const Icon(Icons.remove_rounded)),
            Text(
                HijriService.offset == 0
                    ? ar(0)
                    : '${HijriService.offset > 0 ? '+' : '−'}${ar(HijriService.offset.abs())}',
                textDirection: TextDirection.ltr),
            IconButton(
                tooltip: 'يوم أكثر',
                onPressed: HijriService.offset >= 2 ? null : () => _shiftHijri(1),
                icon: const Icon(Icons.add_rounded)),
          ]),
        ),
      ]),
      if (Backup.supported) ...[
        const SectionTitle('النسخة الاحتياطية'),
        TileGroup(children: [
          RowTile(
              icon: Icons.save_alt_rounded,
              title: 'احفظ نسخة في ملف',
              subtitle: 'العلامة والختمة والمسبحة والإعدادات ومدينتك',
              onTap: _saveBackup),
          RowTile(
              icon: Icons.settings_backup_restore_rounded,
              title: 'استعد من ملف',
              subtitle: 'على هاتف جديد أو بعد إعادة التثبيت',
              onTap: _restoreBackup),
        ]),
      ],
    ];
  }

  Future<void> _shiftHijri(int by) async {
    final prayer = context.read<PrayerState>();
    await HijriService.setOffset(HijriService.offset + by);
    prayer.refresh();
    await _apply(NotificationService.schedulePrayers); // تنبيهات رمضان تتبع التاريخ
  }
}

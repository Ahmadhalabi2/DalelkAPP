import 'dart:async';
import 'package:flutter/widgets.dart';
import 'notification_service.dart';
import 'prayer_times_service.dart';

/// الموقع ومواقيت اليوم، مشتركة بين الرئيسية والصلاة ورمضان والقبلة.
/// يتحدّث مرة كل دقيقة وعند العودة إلى التطبيق.
class PrayerState extends ChangeNotifier with WidgetsBindingObserver {
  SavedLocation? location;
  DateTime now = DateTime.now();
  DailyPrayers? today;
  Timer? _timer;

  PrayerState([this.location]) {
    WidgetsBinding.instance.addObserver(this);
    _tick();
  }

  MapEntry<String, DateTime>? get next =>
      location == null ? null : PrayerTimesService.next(location!, now);

  void _tick() {
    now = DateTime.now();
    final loc = location;
    today = loc == null ? null : PrayerTimesService.calculate(loc, now);
    _timer?.cancel();
    _timer = Timer(Duration(seconds: 60 - now.second), _tick);
    notifyListeners();
  }

  /// يُستدعى بعد اختيار مدينة أو تحديد الموقع: يحفظ ويعيد جدولة التنبيهات.
  Future<void> setLocation(SavedLocation loc) async {
    location = loc;
    _tick();
    await PrayerTimesService.saveLocation(loc);
    await NotificationService.schedulePrayers();
  }

  /// بعد تغيير التقويم الهجري.
  void refresh() => _tick();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }
}

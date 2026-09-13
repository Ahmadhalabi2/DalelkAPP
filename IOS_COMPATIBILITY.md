# توافق التطبيق مع iOS

## ✅ نعم، جميع الصفحات تعمل على iOS!

---

## الصفحات المؤكدة عملها:

| الصفحة | الملف | الحالة |
|--------|-------|--------|
| 📖 القرآن | `lib/screens/quran_screen.dart` | ✅ يعمل |
| 📖 تفصيل السورة | `lib/screens/surah_detail_screen.dart` | ✅ يعمل |
| 🌙 الأذكار | `lib/screens/azkar_screen.dart` | ✅ يعمل |
| 🤲 الأدعية | `lib/screens/other_screens.dart` | ✅ يعمل |
| 🌙 شهر رمضان | `lib/widgets/ramadan_widget.dart` | ✅ يعمل |
| ⏰ مواقيت الصلاة | `lib/screens/prayer_times_screen.dart` | ✅ يعمل |
| 📱 المصباح (مسبحة) | `lib/screens/masbaha_screen.dart` | ✅ يعمل |
| 🎨 الثيم | `lib/services/theme_service.dart` | ✅ يعمل |
| 🔔 الإشعارات | `lib/services/notification_service.dart` | ✅ يعمل |
| 📶 الاتصال | `lib/services/*` | ✅ يعمل |

---

## الحزم المستخدمة (جميعها تدعم iOS):

- `geolocator` - تحديد الموقع ✅
- `flutter_local_notifications` - الإشعارات المحلية ✅
- `firebase_messaging` - Firebase الإشعارات ✅
- `firebase_analytics` - تحليلات ✅
- `cloud_firestore` - قاعدة البيانات ✅
- `shared_preferences` - التخزين المحلي ✅
- `connectivity_plus` - حالة الاتصال ✅
- `hijri` - التقويم الهجري ✅
- `permission_handler` - الصلاحيات ✅

---

## الإذونات المضافة لـ iOS:

```xml
<!-- الموقع -->
NSLocationWhenInUseUsageDescription
NSLocationAlwaysAndWhenInUseUsageDescription

<!-- الإشعارات في الخلفية -->
UIBackgroundModes (fetch, remote-notification)
```

---

## طريقة البناء:

### Android:
```bash
flutter build apk --release
```

### iOS (يتطلب Mac):
```bash
flutter build ios --release
```

أو عبر Xcode:
```bash
open ios/Runner.xcworkspace

# دليل البدء السريع - تطبيق دليلك

## 🚀 البدء السريع (5 دقائق)

### 1️⃣ التحقق من تثبيت Flutter
```bash
flutter doctor
```
إذا لم يكن Flutter مثبتاً، قم بتحميله من: https://flutter.dev

### 2️⃣ الانتقال إلى مجلد المشروع
```bash
cd flutter_dalelk
```

### 3️⃣ تثبيت المكتبات
```bash
flutter pub get
```

### 4️⃣ تشغيل التطبيق
```bash
flutter run
```

## 📱 اختيار الجهاز

### عرض الأجهزة المتاحة
```bash
flutter devices
```

### تشغيل على جهاز محدد
```bash
flutter run -d <device-id>
```

### تشغيل على Chrome (للتطوير السريع)
```bash
flutter run -d chrome
```

## 🎨 الخطوط العربية (اختياري)

التطبيق يعمل بدون الخطوط، لكن لتحسين المظهر:

1. حمّل خطوط Amiri و Cairo من Google Fonts
2. ضعها في مجلد `assets/fonts/`
3. الخطوط المطلوبة:
   - `Amiri-Regular.ttf`
   - `Amiri-Bold.ttf`
   - `Cairo-Regular.ttf`
   - `Cairo-Bold.ttf`

راجع ملف `FONTS_SETUP.md` للتفاصيل.

## 🔧 حل المشاكل الشائعة

### مشكلة: "No devices found"
**الحل:**
- تأكد من تشغيل محاكي Android/iOS
- أو وصل جهازك الفعلي وفعّل وضع المطور

### مشكلة: "Pub get failed"
**الحل:**
```bash
flutter clean
flutter pub get
```

### مشكلة: الخطوط لا تظهر
**الحل:**
- تأكد من وجود ملفات الخطوط في `assets/fonts/`
- أو احذف تعريفات الخطوط من `pubspec.yaml`

### مشكلة: أخطاء في البناء
**الحل:**
```bash
flutter clean
flutter pub get
flutter run
```

## 📦 البناء للإنتاج

### Android APK
```bash
flutter build apk --release
```
الملف سيكون في: `build/app/outputs/flutter-apk/app-release.apk`

### Android App Bundle (للنشر على Google Play)
```bash
flutter build appbundle --release
```

### iOS (يتطلب macOS)
```bash
flutter build ios --release
```

## 🧪 الاختبار

### تشغيل الاختبارات
```bash
flutter test
```

### تحليل الكود
```bash
flutter analyze
```

## 📊 معلومات المشروع

- **اللغة**: Dart
- **Framework**: Flutter
- **الحد الأدنى لـ SDK**: 3.0.0
- **المنصات المدعومة**: Android, iOS, Web

## 🆘 الدعم

إذا واجهت أي مشاكل:
1. راجع ملف `README.md`
2. راجع ملف `TODO.md` للمهام المعروفة
3. تحقق من Flutter documentation: https://docs.flutter.dev

## 🎯 الخطوات التالية

بعد تشغيل التطبيق بنجاح:
1. استكشف الشاشات المختلفة
2. جرب المسبحة الإلكترونية
3. تصفح القرآن الكريم
4. اقرأ الأذكار اليومية
5. تحقق من أوقات الصلاة

---

**نسأل الله أن ينفع بهذا العمل** 🤲

﴿ رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنتَ السَّمِيعُ الْعَلِيمُ ﴾

# خطة الأتمتة الشاملة للإشعارات

## ملخص المشروع

المشروع الحالي يحتوي على نظامين للإشعارات:
1. **الإشعارات المحلية** - تعمل بدون internet وموجودة في `NotificationService`
2. **إشعارات Firebase** - موجودة لكن غير مفعلة بشكل كامل

## المهمة المطلوبة (الخيار 4)

**إضافة مواقيت الصلاة الحية لـ Firebase Cloud Functions**

بدلاً من المواقيت الثابتة، سيتم جلب المواقيت الحقيقية من API وإرسالها للإشعار.

---

## الملفات المطلوب تعديلها:

### 1. `lib/main.dart`
- إلغاء تعليق subscribeToTopic
- تفعيل الاشتراك بالمواضيع

### 2. `lib/services/notification_service.dart`
- تحسين دالة حساب الإشعارات
- إضافة دعم للأذكار اليومية

### 3. `lib/screens/prayer_times_screen.dart`
- تفعيل إشعارات الأذكار عند تحميل الصفحة

### 4. `firebase-functions/index.js`
- إضافة API لجلب مواقيت الصلاة الحقيقية
- تحديث دوال الإشعار لاستخدام المواقيت الحية
- إضافة دعم للأذكار العشوائية

---

## خطوات التنفيذ:

### الخطوة 1: تفعيل اشتراكات Firebase في main.dart
```dart
await FirebaseNotificationService.subscribeToPrayerNotifications();
await FirebaseNotificationService.subscribeToAzkarNotifications();
```

### الخطوة 2: تحديث Firebase Functions بجلب مواقيت الصلاة الحقيقية
- استخدام API مواقيت الصلاة
- إرسال الإشعار بالموعد الفعلي

### الخطوة 3: إضافة أذكار عشوائية
- إضافة قائمة أذكار في Cloud Functions
- إرسال ذكر عشوائي مع كل إشعار

### الخطوة 4: تحسين NotificationService
- إضافة دوال للأذكار اليومية
- تحسين إدارة الأذونات

---

## النتيجة النهائية:

1. ✅ إشعارات محلية لمواقيت الصلاة بناءً على موقع المستخدم
2. ✅ إشعارات Firebase Topic للمواقيت والأذكار
3. ✅ مواقيت الصلاة الحقيقية (وليس ثابتة)
4. ✅ أذكار عشوائية مع الإشعارات
5. ✅ دعم الوضع Offline

---

## المتابعة المطلوبة:

```bash
cd firebase-functions
npm install
firebase deploy --only functions
```


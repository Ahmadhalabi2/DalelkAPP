# إعداد Firebase

يُستخدم Firebase للرسائل العامة من إدارة التطبيق فقط. إشعارات الصلاة والأذكار محلية ولا تحتاجه.

1. افتح [Firebase Console](https://console.firebase.google.com/) واختر المشروع.
2. أضف تطبيق Android باسم الحزمة `com.dalelk.dalelk`.
3. نزّل `google-services.json` وضعه في `android/app/`. الملف مستثنى من Git، فلا ترفعه.
4. شغّل `flutter pub get` ثم `flutter run`.

## إرسال رسالة للجميع

من Firebase Console ← Messaging ← حملة جديدة، واختر الموضوع `dalelk_general`.

لفتح شاشة محددة عند الضغط أضف في البيانات المخصصة المفتاح `screen` بإحدى القيم: `home` أو `prayer_times` أو `azkar` أو `quran`.

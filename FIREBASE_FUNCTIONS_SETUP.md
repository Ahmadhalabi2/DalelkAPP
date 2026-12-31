# دوال Firebase

توجد دالة واحدة، `broadcast`، ترسل رسالة لكل المستخدمين ولا يستطيع استدعاءها إلا مشرف.

## النشر

```bash
npm install -g firebase-tools
cd firebase-functions
npm install
firebase deploy --only functions
```

إذا كانت النسخة القديمة منشورة، فسيسألك الأمر عن حذف الدوال التي لم تعد موجودة (`checkPrayerTimes` و`sendPrayerNotification` وغيرها). وافق على الحذف، لأنها كانت تُستدعى بدون تحقق من الهوية.

## منح صلاحية المشرف

مرة واحدة لكل حساب، من جهاز لديه صلاحية على المشروع:

```js
const admin = require('firebase-admin');
admin.initializeApp();
admin.auth().setCustomUserClaims('USER_UID', { admin: true });
```

يجب أن يسجّل المشرف الدخول من جديد حتى تعمل الصلاحية.

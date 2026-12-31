const functions = require('firebase-functions/v1');
const admin = require('firebase-admin');

admin.initializeApp();

// إشعارات الصلاة والأذكار تُجدول محلياً على كل جهاز حسب موقعه،
// لذلك لا توجد هنا دوال مجدولة. هذه الدالة للرسائل العامة فقط.
//
// condition تصل كل جهاز مرة واحدة، وتشمل الإصدارات القديمة من التطبيق
// التي ما زالت مشتركة في prayer_notifications.
const EVERYONE = "'dalelk_general' in topics || 'prayer_notifications' in topics";
const SCREENS = ['home', 'prayer_times', 'azkar', 'quran'];

/**
 * رسالة لكل المستخدمين. تتطلب حساباً لديه custom claim: { admin: true }
 * (طريقة منحها في FIREBASE_FUNCTIONS_SETUP.md)
 */
exports.broadcast = functions.https.onCall(async (data, context) => {
  if (!context.auth || context.auth.token.admin !== true) {
    throw new functions.https.HttpsError('permission-denied', 'Admins only');
  }

  const title = typeof data?.title === 'string' ? data.title.trim() : '';
  const body = typeof data?.body === 'string' ? data.body.trim() : '';
  if (!title || !body || title.length > 100 || body.length > 1000) {
    throw new functions.https.HttpsError(
      'invalid-argument', 'title (1-100) and body (1-1000) are required');
  }
  const screen = SCREENS.includes(data.screen) ? data.screen : 'home';

  await admin.messaging().send({
    notification: { title, body },
    data: { source: 'dalelk', screen },
    condition: EVERYONE,
  });
  return { success: true };
});

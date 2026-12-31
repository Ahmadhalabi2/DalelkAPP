import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';

/// رسائل عامة من إدارة التطبيق فقط. الصلاة والأذكار تُجدول محلياً على الجهاز.
class FirebaseNotificationService {
  static const generalTopic = 'dalelk_general';

  // كانت ترسل مواقيت دمشق لكل المستخدمين وتتكرر مع الإشعارات المحلية
  static const _retiredTopics = ['prayer_notifications', 'azkar_notifications'];

  static const _routes = {
    'home': '/home',
    'prayer_times': '/prayer-times',
    'azkar': '/azkar',
    'quran': '/quran',
  };

  static bool _started = false;

  static Future<void> init() async {
    if (_started || Firebase.apps.isEmpty) return;
    _started = true;
    final fcm = FirebaseMessaging.instance;

    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n == null || !_isAllowed(m)) return;
      NotificationService.show(n.title ?? 'دليلك', n.body ?? '',
          route: _routes[m.data['screen']]);
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_open);
    final initial = await fcm.getInitialMessage();
    if (initial != null) _open(initial);

    try {
      await fcm.subscribeToTopic(generalTopic);
      for (final t in _retiredTopics) {
        await fcm.unsubscribeFromTopic(t);
      }
    } catch (e) {
      debugPrint('FCM topics: $e'); // بدون إنترنت — يُعاد في التشغيل القادم
    }
  }

  static bool _isAllowed(RemoteMessage m) =>
      !m.data.containsKey('source') || m.data['source'] == 'dalelk';

  static void _open(RemoteMessage m) {
    if (_isAllowed(m)) NotificationService.openRoute(_routes[m.data['screen']]);
  }
}

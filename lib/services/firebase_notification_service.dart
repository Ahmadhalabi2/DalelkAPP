import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firestore_service.dart';

class FirebaseNotificationService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  
  // Token for this device - can be used to send targeted notifications
  static String? deviceToken;

  // Initialize Firebase Messaging (Works offline - just gets token)
  static Future<void> init() async {
    try {
      // Request permission
      await _requestPermission();
    } catch (e) {
      debugPrint('FCM permission failed (offline): $e');
    }
    
    // Try to get token (will fail if no internet)
    try {
      deviceToken = await _firebaseMessaging.getToken();
      debugPrint("FCM Token: $deviceToken");
      
      // Save token locally for reference
      if (deviceToken != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('fcm_token', deviceToken!);
        
        // Try to save to Firestore (will fail offline)
        try {
          final userId = await FirestoreService.getUserId();
          await FirestoreService.saveUserData(
            userId: userId,
            fcmToken: deviceToken!,
          );
        } catch (e) {
          debugPrint('Firestore save failed (offline): $e');
        }
      }
    } catch (e) {
      debugPrint('FCM token failed (offline): $e');
    }
    
    // Subscribe to topics (will fail offline - handled by try-catch)
    try {
      await subscribeToPrayerNotifications();
      await subscribeToAzkarNotifications();
    } catch (e) {
      debugPrint('FCM subscription failed (offline): $e');
    }
    
    // Handle foreground messages (only works with Firebase)
    try {
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
      
      final initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        _handleInitialMessage(initialMessage);
      }
    } catch (e) {
      debugPrint('FCM message handlers failed: $e');
    }
  }

  // Request notification permission
  static Future<void> _requestPermission() async {
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    debugPrint('🔔 FCM permission: ${settings.authorizationStatus}');
  }

  // ===== قائمة بيضاء للـ topics المسموح بها =====
  static const Set<String> _allowedTopics = {
    'prayer_notifications',
    'azkar_notifications',
    'dalelk_updates',
    'dalelk_general',
  };

  // ===== فلتر الرسائل - يرفض أي رسالة غير موثوقة =====
  static bool _isAllowedMessage(RemoteMessage message) {
    // (1) يجب أن تحتوي الرسالة على بيانات من تطبيق دليلك
    final data = message.data;

    // إذا كانت الرسالة تحتوي على مصدر مختلف — ارفضها
    if (data.containsKey('source') && data['source'] != 'dalelk') {
      debugPrint('🚫 Message blocked: unknown source "${data['source']}"');
      return false;
    }

    // (2) فحص الـ topic إذا كان موجوداً
    final topic = data['topic'] as String?;
    if (topic != null && !_allowedTopics.contains(topic)) {
      debugPrint('🚫 Message blocked: unauthorized topic "$topic"');
      return false;
    }

    // (3) فحص محتوى العنوان — إذا بدا وكأنه إعلان تجاري، ارفضه
    final title = (message.notification?.title ?? '').toLowerCase();
    final body = (message.notification?.body ?? '').toLowerCase();
    final adKeywords = [
      'kfc', 'offer', 'عرض', 'خصم', 'sale', 'buy', 'discount',
      'promo', 'deal', 'win', 'prize', 'اشتر', 'تخفيض',
    ];
    for (final kw in adKeywords) {
      if (title.contains(kw) || body.contains(kw)) {
        debugPrint('🚫 Message blocked: ad keyword "$kw" detected');
        return false;
      }
    }

    return true;
  }

  // Handle foreground messages (when app is open)
  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    debugPrint('📩 Foreground message received: ${message.notification?.title}');

    // فلتر — تجاهل أي رسالة غير موثوقة
    if (!_isAllowedMessage(message)) return;

    await _showNotification(
      title: message.notification?.title ?? 'دليلك',
      body: message.notification?.body ?? '',
      payload: message.data.toString(),
    );
  }

  // Handle when app is opened from notification (background)
  static Future<void> _handleMessageOpenedApp(RemoteMessage message) async {
    debugPrint('📲 Notification tapped (background): ${message.notification?.title}');
    if (!_isAllowedMessage(message)) return;
    _navigateToScreen(message.data);
  }

  // Handle initial message (when app was terminated)
  static Future<void> _handleInitialMessage(RemoteMessage message) async {
    debugPrint('🚀 Initial message on launch: ${message.notification?.title}');
    if (!_isAllowedMessage(message)) return;
    _navigateToScreen(message.data);
  }

  // Show local notification
  static Future<void> _showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _notificationsPlugin.initialize(initializationSettings);

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'dalelk_channel',
      'دليلك الإشعارات',
      channelDescription: 'إشعارات تطبيق دليلك',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      platformChannelSpecifics,
      payload: payload,
    );
  }

  // Navigate to appropriate screen based on notification data
  static void _navigateToScreen(Map<String, dynamic> data) {
    String? screen = data['screen'];
    debugPrint('🧭 Navigate to screen: $screen');
  }

  // Subscribe to a topic (for grouping devices)
  static Future<void> subscribeToTopic(String topic) async {
    await _firebaseMessaging.subscribeToTopic(topic);
    debugPrint('✅ Subscribed to topic: $topic');
  }

  // Unsubscribe from a topic
  static Future<void> unsubscribeFromTopic(String topic) async {
    await _firebaseMessaging.unsubscribeFromTopic(topic);
    debugPrint('❌ Unsubscribed from topic: $topic');
  }

  // Subscribe to prayer notifications topic
  static Future<void> subscribeToPrayerNotifications() async {
    await subscribeToTopic('prayer_notifications');
  }

  // Subscribe to azkar notifications topic
  static Future<void> subscribeToAzkarNotifications() async {
    await subscribeToTopic('azkar_notifications');
  }

  // Get saved device token
  static Future<String?> getSavedToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('fcm_token');
  }
}


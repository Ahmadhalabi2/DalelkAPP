import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class PermissionService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  
  // Request all required permissions
  static Future<bool> requestAllPermissions() async {
    debugPrint('Starting permission requests...');
    
    // 1. Request location permission
    final locationStatus = await Permission.location.request();
    if (locationStatus.isGranted) {
      debugPrint('Location permission granted');
    } else {
      debugPrint('Location permission status: $locationStatus');
    }

    // 2. Request notification permission (important for Android 13+)
    final notificationStatus = await Permission.notification.request();
    debugPrint('Notification permission status: $notificationStatus');
    
    if (notificationStatus.isGranted) {
      debugPrint('Notification permission granted');
    } else if (notificationStatus.isDenied) {
      debugPrint('Notification permission denied - need to show settings');
    } else if (notificationStatus.isPermanentlyDenied) {
      debugPrint('Notification permission permanently denied - need to open settings');
    }

    // 3. Request schedule exact alarm permission (Android 12+)
    final alarmStatus = await Permission.scheduleExactAlarm.request();
    debugPrint('Schedule exact alarm permission status: $alarmStatus');
    
    if (alarmStatus.isGranted) {
      debugPrint('Alarm permission granted');
    } else {
      debugPrint('Alarm permission status: $alarmStatus');
    }

    // 4. Also check if notifications are enabled at system level
    try {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin = 
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        final bool? systemEnabled = await androidPlugin.areNotificationsEnabled();
        debugPrint('System notifications enabled: $systemEnabled');
      }
    } catch (e) {
      debugPrint('Error checking system notifications: $e');
    }

    return true;
  }

  // Request to disable battery optimization (CRITICAL for notifications)
  static Future<bool> requestBatteryOptimizationExemption() async {
    try {
      // Request to ignore battery optimizations
      final status = await Permission.ignoreBatteryOptimizations.request();
      
      if (status.isGranted) {
        debugPrint('Battery optimization exemption granted');
        return true;
      } else if (status.isPermanentlyDenied) {
        debugPrint('Battery optimization permanently denied - user must enable manually');
        return false;
      } else {
        debugPrint('Battery optimization status: $status');
        return false;
      }
    } catch (e) {
      debugPrint('Error requesting battery optimization exemption: $e');
      return false;
    }
  }

  // Check if battery optimization is disabled
  static Future<bool> isBatteryOptimizationDisabled() async {
    try {
      final status = await Permission.ignoreBatteryOptimizations.status;
      return status.isGranted;
    } catch (e) {
      debugPrint('Error checking battery optimization status: $e');
      return false;
    }
  }

  // Show dialog to guide user to disable battery optimization
  static Future<void> showBatteryOptimizationDialog(BuildContext context) async {
    final isDisabled = await isBatteryOptimizationDisabled();
    
    if (!isDisabled && context.mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.battery_charging_full, color: Color(0xFF1b4332)),
              SizedBox(width: 10),
              Text('تحسين البطارية', style: TextStyle(fontSize: 18)),
            ],
          ),
          content: const Text(
            'لض وصول إشعارات مواقيت الصلاة والأذكار بشكل منتظم، يرجى تعطيل تحسين البطارية لهذا التطبيق.\n\n'
            'الخطوات:\n'
            '1. اضغط "فتح الإعدادات"\n'
            '2. ابحث عن تطبيق "دليلك"\n'
            '3. اختر "عدم تحسين البطارية" أو "Unrestricted"',
            textAlign: TextAlign.right,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('لاحقاً'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: const Color(0xFF1b4332),
              ),
              child: const Text('فتح الإعدادات'),
            ),
          ],
        ),
      );
    }
  }

  // Request Firebase Cloud Messaging permission
  static Future<bool> requestFCMPermission() async {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    
    debugPrint('FCM Permission status: ${settings.authorizationStatus}');
    return settings.authorizationStatus == AuthorizationStatus.authorized;
  }

  // Check if notifications are enabled
  static Future<bool> areNotificationsEnabled() async {
    final status = await Permission.notification.status;
    return status.isGranted;
  }

  // Check if location is enabled
  static Future<bool> isLocationEnabled() async {
    final status = await Permission.location.status;
    return status.isGranted;
  }

  // Check if alarm permission is granted
  static Future<bool> isAlarmPermissionGranted() async {
    final status = await Permission.scheduleExactAlarm.status;
    return status.isGranted;
  }

  // Open app settings
  static Future<void> openSettings() async {
    await openAppSettings();
  }
  
  // Request notification permission with explicit callback for Android 13+
  static Future<bool> requestNotificationPermission() async {
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = 
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final bool? granted = await androidPlugin.requestNotificationsPermission();
      debugPrint('Android notification permission result: $granted');
      return granted ?? false;
    }
    
    // Fallback to permission_handler
    final status = await Permission.notification.request();
    return status.isGranted;
  }
  
  // Request exact alarm permission for Android 12+
  static Future<bool> requestExactAlarmPermission() async {
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = 
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final bool? granted = await androidPlugin.requestExactAlarmsPermission();
      debugPrint('Android exact alarm permission result: $granted');
      return granted ?? false;
    }
    
    // Fallback to permission_handler
    final status = await Permission.scheduleExactAlarm.request();
    return status.isGranted;
  }
}


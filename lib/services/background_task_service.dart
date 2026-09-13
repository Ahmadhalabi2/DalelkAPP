// import 'package:workmanager/workmanager.dart';
// import 'package:flutter/foundation.dart';
// import 'notification_service.dart';
// import '../data/azkar_data.dart';

// const String dailyAzkarRefreshTask = 'dailyAzkarRefreshTask';

// /// Background callback for WorkManager
// @pragma('vm:entry-point')
// void callbackDispatcher() {
//   Workmanager().executeTask((task, inputData) async {
//     debugPrint('Background task started: $task');
    
//     try {
//       switch (task) {
//         case dailyAzkarRefreshTask:
//           // Refresh azkar notifications with new random azkar
//           await NotificationService.init();
//           await NotificationService.scheduleAllAzkarNotifications();
//           debugPrint('Daily azkar refreshed successfully');
//           break;
//       }
//     } catch (e) {
//       debugPrint('Background task error: $e');
//     }
    
//     return true;
//   });
// }

// class BackgroundTaskService {
//   /// Initialize WorkManager and register background tasks
//   static Future<void> init() async {
//     await Workmanager().initialize(
//       callbackDispatcher,
//       isInDebugMode: false,
//     );
    
//     debugPrint('WorkManager initialized');
//   }
  
//   /// Register daily azkar refresh task (runs at midnight)
//   static Future<void> registerDailyAzkarRefresh() async {
//     await Workmanager().registerPeriodicTask(
//       dailyAzkarRefreshTask,
//       dailyAzkarRefreshTask,
//       frequency: const Duration(hours: 24),
//       initialDelay: const Duration(hours: 12), // First run after 12 hours
//       constraints: Constraints(
//         networkType: NetworkType.not_required,
//         requiresBatteryNotLow: false,
//         requiresCharging: false,
//         requiresDeviceIdle: false,
//         requiresStorageNotLow: false,
//       ),
//       inputData: {'refresh': true},
//     );
    
//     debugPrint('Daily azkar refresh task registered');
//   }
  
//   /// Cancel all background tasks
//   static Future<void> cancelAllTasks() async {
//     await Workmanager().cancelAll();
//     debugPrint('All background tasks cancelled');
//   }
  
//   /// Schedule one-time refresh (useful when user enables azkar notifications)
//   static Future<void> scheduleImmediateAzkarRefresh() async {
//     await Workmanager().registerOneOffTask(
//       '${dailyAzkarRefreshTask}_immediate',
//       dailyAzkarRefreshTask,
//       initialDelay: const Duration(seconds: 5),
//     );
    
//     debugPrint('Immediate azkar refresh scheduled');
//   }
// }


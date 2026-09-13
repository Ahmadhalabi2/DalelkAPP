# Firebase Cloud Messaging Integration Plan

## Information Gathered:

1. **Current Notification System:**
   - Uses `flutter_local_notifications` package for local notifications
   - `NotificationService` class handles scheduling prayer time notifications and azkar notifications
   - `PermissionService` handles notification permissions
   - AndroidManifest.xml has necessary permissions and receivers for local notifications

2. **Project Structure:**
   - Flutter app named "dalelk" (دليلك)
   - Uses Provider for state management
   - Has location services for prayer times
   - Target: Android with minSdk configured

## Plan:

### Step 1: Add Firebase Dependencies
- Add `firebase_core`, `firebase_messaging`, `firebase_analytics` to pubspec.yaml

### Step 2: Configure Android for Firebase
- Add google-services.json to android/app/
- Modify android/app/build.gradle.kts to apply google-services plugin
- Update minSdk to 21 (required for Firebase)

### Step 3: Update AndroidManifest.xml
- Add Firebase Messaging service
- Keep existing local notification receivers for fallback

### Step 4: Create Firebase Notification Service
- Create new `firebase_notification_service.dart` 
- Handle foreground messages
- Handle background messages
- Implement notification display for both states
- Request FCM token for device identification

### Step 5: Update Main.dart
- Initialize Firebase before notifications
- Update permission requests

### Step 6: Update Permission Service
- Add Firebase-specific permission handling

## Dependent Files to be Edited:
1. `pubspec.yaml` - Add Firebase dependencies
2. `android/app/build.gradle.kts` - Add google-services plugin
3. `android/app/src/main/AndroidManifest.xml` - Add FCM service
4. `lib/services/notification_service.dart` - Add FCM handling
5. `lib/services/permission_service.dart` - Add FCM permissions
6. `lib/main.dart` - Initialize Firebase

## Followup Steps:
1. Run `flutter pub get` to install dependencies
2. Create google-services.json from Firebase Console
3. Test notification sending from Firebase Console
4. Build and verify on Android device


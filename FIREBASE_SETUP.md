# Firebase Setup Guide for Dalelk App

## Overview
This document explains how to set up Firebase Cloud Messaging (FCM) to enable real-time push notifications for the Dalelk app.

## What was implemented

The following changes were made to integrate Firebase Cloud Messaging:

1. **pubspec.yaml** - Added Firebase dependencies:
   - firebase_core
   - firebase_messaging
   - firebase_analytics

2. **android/app/build.gradle.kts** - Added Google Services plugin and set minSdk to 21

3. **android/settings.gradle.kts** - Added Google Services plugin

4. **AndroidManifest.xml** - Added Firebase Messaging service

5. **FirebaseMessagingService.kt** - Created Kotlin service for handling FCM

6. **firebase_notification_service.dart** - Created Flutter service for:
   - Getting device FCM token
   - Handling foreground notifications
   - Handling background notifications
   - Subscribing to topics (prayer_notifications, azkar_notifications)

7. **main.dart** - Added Firebase initialization

8. **permission_service.dart** - Added FCM permission handling

---

## Required: Add google-services.json

Before building the app, you must add the `google-services.json` file from Firebase Console:

### Steps to get google-services.json:

1. **Go to Firebase Console**: https://console.firebase.google.com/

2. **Create a new project** (or use existing):
   - Click "Add project"
   - Enter project name: "dalelk" or similar
   - Disable Google Analytics (optional, or enable it)
   - Create project

3. **Register your Android app**:
   - Click the Android icon to add an Android app
   - Package name: `com.dalelk.dalelk`
   - App nickname: "Dalelk"
   - Click "Register app"

4. **Download google-services.json**:
   - Click "Download google-services.json"
   - Move the file to: `android/app/google-services.json`

5. **Continue setup**:
   - Click "Next" through the remaining steps
   - You can skip the Kotlin/Gradle setup steps as we've already done them

---

## How Push Notifications Work

### Local Notifications (Already existed)
- Notifications scheduled on the device itself
- Works offline
- Good for prayer times based on location

### Firebase Cloud Messaging (New)
- Real push notifications from a server
- Works even when app is closed
- Can target specific users or groups
- Can send notifications from Firebase Console or your own server

### Topics Subscription
Users can subscribe to topics:
- `prayer_notifications` - For prayer time notifications
- `azkar_notifications` - For morning/evening azkar

---

## Testing Notifications

### Test with Firebase Console:
1. Go to Firebase Console → Your Project
2. Navigate to "Engage" → "Cloud Messaging"
3. Click "New Notification"
4. Enter title and body
5. Click "Test on Device"
6. Enter the FCM token (you can get it from app logs or SharedPreferences)

### Or use the local notification system:
The existing local notification system still works for prayer times. Use both together:
- Local notifications: For automatic prayer time notifications based on user location
- Firebase notifications: For sending reminders, announcements, or updates from the server

---

## Building the App

After adding google-services.json:

```bash
cd c:/Users/S I N O/Desktop/dalelk/flutter_dalelk
flutter pub get
flutter build apk --debug
```

---

## Troubleshooting

### Common Issues:

1. **App crashes on start**:
   - Check that google-services.json is in the correct location
   - Ensure package name matches (com.dalelk.dalelk)

2. **Notifications not received**:
   - Check that notification permission is granted
   - Check logcat for FCM token registration

3. **Build errors**:
   - Ensure minSdk is 21 or higher
   - Make sure all Firebase dependencies downloaded correctly


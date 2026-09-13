# Firebase Cloud Functions Setup Guide

## Overview
This guide explains how to set up Firebase Cloud Functions to send automated prayer times and azkar notifications.

## Prerequisites
1. Node.js installed (v18 or higher)
2. Firebase CLI installed: `npm install -g firebase-tools`
3. Firebase project created at https://console.firebase.google.com/

---

## Step 1: Initialize Firebase Cloud Functions

```bash
# Navigate to your project directory
cd c:/Users/S I N O/Desktop/dalelk/flutter_dalelk

# Initialize Firebase in your project
firebase init functions
```

**Follow the prompts:**
- Select your Firebase project
- What language do you want to use? → **JavaScript** (or TypeScript if you prefer)
- Do you want to use ESLint? → **No** (optional)
- Do you want to install dependencies with npm? → **Yes**

---

## Step 2: Copy the Cloud Functions Code

After initialization, replace the contents of `functions/index.js` with the code from:
`firebase-functions/index.js`

Also update `functions/package.json` dependencies to include:
```json
{
  "dependencies": {
    "firebase-admin": "^11.11.0",
    "firebase-functions": "^4.5.0",
    "node-cron": "^3.0.3"
  }
}
```

---

## Step 3: Enable Cloud Functions & Firestore

### Enable Cloud Functions:
1. Go to Firebase Console → Your Project
2. Navigate to **Build** → **Functions**
3. Click "Get Started" (if not enabled)

### Enable Firestore Database:
1. Go to Firebase Console → Your Project
2. Navigate to **Build** → **Firestore Database**
3. Click "Create Database"
4. Select location (e.g., us-central1)
5. Start in **Test Mode** (or set proper security rules)

---

## Step 4: Deploy Cloud Functions

```bash
cd firebase-functions
npm install
firebase deploy --only functions
```

---

## Step 5: Test the Notifications

### Test via Firebase Console:
1. Go to Firebase Console → Engage → Cloud Messaging
2. Create New Notification
3. Select topic: `prayer_notifications` or `azkar_notifications`
4. Set title and body
5. Click "Send Test Message"

### Test via HTTP Functions:
After deploying, you can call the functions:

```
# Test prayer notification
https://us-central1-YOUR_PROJECT.cloudfunctions.net/sendPrayerNotification?prayer=Fajr

# Test azkar notification
https://us-central1-YOUR_PROJECT.cloudfunctions.net/sendAzkarNotification?type=morning

# Test broadcast
https://us-central1-YOUR_PROJECT.cloudfunctions.net/broadcast?title=Hello&body=Test
```

---

## Scheduled Notifications

The Cloud Functions are configured to send notifications automatically at these times:

### Prayer Times (Asia/Damascus timezone):
| Prayer | Time |
|--------|------|
| Fajr | 4:30 AM |
| Dhuhr | 12:30 PM |
| Asr | 3:45 PM |
| Maghrib | 6:30 PM |
| Isha | 8:00 PM |

### Azkar:
| Type | Time |
|------|------|
| Morning (Sabah) | 6:00 AM |
| Evening (Masa') | 6:00 PM |
| Sleep (Nawm) | 10:00 PM |

---

## Customizing Prayer Times

To change prayer times, edit `firebase-functions/index.js`:

```javascript
const prayerTimesData = {
  Fajr: { hour: 4, minute: 30 },  // Change these values
  Dhuhr: { hour: 12, minute: 30 },
  Asr: { hour: 15, minute: 45 },
  Maghrib: { hour: 18, minute: 30 },
  Isha: { hour: 20, minute: 0 }
};
```

Then redeploy:
```bash
firebase deploy --only functions
```

---

## Troubleshooting

### Functions not triggering:
- Check Firebase Console → Functions → Logs
- Verify Cloud Scheduler is enabled

### Notifications not received:
- Verify user is subscribed to topic
- Check notification permission on device
- Check Firebase Console → Cloud Messaging → Analytics

### Deployment errors:
- Make sure billing is enabled (Blaze plan)
- Check Node.js version compatibility


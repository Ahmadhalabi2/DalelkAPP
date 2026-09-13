const functions = require('firebase-functions');
const admin = require('firebase-admin');
const cron = require('node-cron');

admin.initializeApp();

// ============================================
// API Configuration
// ============================================
const fetch = (...args) => import('node-fetch').then(({default: fetch}) => fetch(...args));

// Using Aladhan API for prayer times (free, no auth required)
const PRAYER_TIMES_API = 'https://api.aladhan.com/v1/timings';

// Default coordinates (Damascus, Syria) - can be customized
const DEFAULT_CITY = {
  name: 'Damascus',
  country: 'Syria',
  latitude: 33.5138,
  longitude: 36.2765,
  timezone: 'Asia/Damascus'
};

// List of major cities for prayer times
const CITIES = [
  { name: 'Damascus', country: 'Syria', latitude: 33.5138, longitude: 36.2765, timezone: 'Asia/Damascus' },
  { name: 'Amman', country: 'Jordan', latitude: 31.9454, longitude: 35.9284, timezone: 'Asia/Amman' },
  { name: 'Cairo', country: 'Egypt', latitude: 30.0444, longitude: 31.2357, timezone: 'Africa/Cairo' },
  { name: 'Riyadh', country: 'Saudi Arabia', latitude: 24.7136, longitude: 46.6753, timezone: 'Asia/Riyadh' },
  { name: 'Dubai', country: 'UAE', latitude: 25.2048, longitude: 55.2708, timezone: 'Asia/Dubai' },
  { name: 'Kuwait', country: 'Kuwait', latitude: 29.3759, longitude: 47.9774, timezone: 'Asia/Kuwait' },
  { name: 'Baghdad', country: 'Iraq', latitude: 33.3152, longitude: 44.3661, timezone: 'Asia/Baghdad' },
  { name: 'Mecca', country: 'Saudi Arabia', latitude: 21.3891, longitude: 39.8579, timezone: 'Asia/Mecca' },
  { name: 'Medina', country: 'Saudi Arabia', latitude: 24.5247, longitude: 39.5692, timezone: 'Asia/Mecca' },
  { name: 'Beirut', country: 'Lebanon', latitude: 33.8938, longitude: 35.5018, timezone: 'Asia/Beirut' }
];

// Notification settings (minutes before prayer to send notification)
const NOTIFICATION_MINUTES_BEFORE = 5;

// Track sent notifications to avoid duplicates
let sentNotificationsToday = new Set();

// ============================================
// Azkar Database
// ============================================
const morningAzkar = [
  'لا إله إلا الله وحده لا شريك له له الملك وله الحمد وهو على كل شيء قدير',
  'أصبحنا وأصبح الملك لله والحمد لله لا إله إلا الله وحده لا شريك له',
  'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
  'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
  'اللهم إني أسألك العافية في الدنيا والآخرة',
  'سبحان الله وبحمده عدد خلقه ورضا نفسه وزنة عرشه ومداد كلماته',
  'أَصْبَحْنَا عَلَى فِطْرَةِ الْإِسْلَامِ وَعَلَى كَلِمَةِ الْإِخْلَاصِ',
  'اللهم أنت ربي لا إله إلا أنت خلقتني وأنا عبدك وأنا على عهدك ووعدك ما استطعت',
  'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
  'أسأل الله أن يبارك في يومي وكل أيامي'
];

const eveningAzkar = [
  'أعوذ بكلمات الله التامات من شر ما خلق',
  'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ',
  'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ الَّتِي لَا يُجَاوِزُهَا بَرٌّ وَلَا فَاجِرٌ',
  'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ',
  'اللهم إني أمسيت لك slave وأنت ربي',
  'أَعُوذُ بِعِزَّةِ اللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَلْقَى وَأَذْهَبُ',
  'لا إله إلا الله وحده لا شريك له له الملك وله الحمد يحيي ويميت',
  'أسأل اللهProtection of my soul and my family tonight'
];

const sleepAzkar = [
  'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ قُلْ هُوَ اللَّهُ أَحَدٌ',
  'اللهم رب جبرائيل وميكائل وإسرافيل فاطر السماوات والأرض',
  'أَعُوذُ بِرَبِّ النَّاسِ مَلِكِ النَّاسِ إِلَهِ النَّاسِ',
  'بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي وَبِكَ أَرْفَعُهُ',
  'اللهم انصرنا على أعداء الدين',
  'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ'
];

// Random azkar selection
function getRandomAzkar(azkarList) {
  return azkarList[Math.floor(Math.random() * azkarList.length)];
}

// ============================================
// API Functions
// ============================================

/**
 * Fetch prayer times from Aladhan API
 */
async function fetchPrayerTimes(city = DEFAULT_CITY) {
  const today = new Date();
  const date = `${today.getDate()}-${today.getMonth() + 1}-${today.getFullYear()}`;
  
  const url = `${PRAYER_TIMES_API}/${date}?latitude=${city.latitude}&longitude=${city.longitude}&method=3`;
  
  try {
    const response = await fetch(url);
    const data = await response.json();
    
    if (data.code === 200) {
      return {
        success: true,
        city: city.name,
        country: city.country,
        timings: data.data.timings,
        date: data.data.date
      };
    }
    return { success: false, error: 'API error' };
  } catch (error) {
    console.log('Error fetching prayer times:', error);
    return { success: false, error: error.message };
  }
}

// ============================================
// Helper Functions
// ============================================

/**
 * Get current time in Damascus timezone
 */
function getCurrentTimeInDamascus() {
  return new Date(new Date().toLocaleString('en-US', { timeZone: 'Asia/Damascus' }));
}

/**
 * Parse prayer time string to Date object
 */
function parsePrayerTime(timeStr, baseDate = new Date()) {
  if (!timeStr) return null;
  const [hours, minutes] = timeStr.split(':');
  const date = new Date(baseDate);
  date.setHours(parseInt(hours), parseInt(minutes), 0, 0);
  return date;
}

/**
 * Check if current time is within notification window for a prayer
 * Returns true if we should send notification now
 */
function shouldSendNotification(prayerTimeStr, notificationKey) {
  const now = getCurrentTimeInDamascus();
  const prayerTime = parsePrayerTime(prayerTimeStr, now);
  
  if (!prayerTime) return false;
  
  // Calculate notification time (X minutes before prayer)
  const notificationTime = new Date(prayerTime.getTime() - (NOTIFICATION_MINUTES_BEFORE * 60 * 1000));
  
  // Check if current time is within 2 minutes of notification time
  const diffMs = Math.abs(now.getTime() - notificationTime.getTime());
  const diffMinutes = diffMs / (1000 * 60);
  
  // Return true if within 2 minutes window and not already sent today
  const todayKey = `${notificationKey}_${now.toDateString()}`;
  
  if (diffMinutes <= 2 && !sentNotificationsToday.has(todayKey)) {
    sentNotificationsToday.add(todayKey);
    return true;
  }
  
  return false;
}

/**
 * Format prayer time for display
 */
function formatTime(time24) {
  if (!time24) return '';
  const [hours, minutes] = time24.split(':');
  const h = parseInt(hours);
  const ampm = h >= 12 ? 'مساءً' : 'صباحاً';
  const h12 = h % 12 || 12;
  return `${h12}:${minutes} ${ampm}`;
}

/**
 * Reset sent notifications at midnight
 */
function resetDailyNotifications() {
  const now = getCurrentTimeInDamascus();
  // Reset at midnight Damascus time
  if (now.getHours() === 0 && now.getMinutes() === 0) {
    sentNotificationsToday.clear();
  }
}

// ============================================
// Notification Functions
// ============================================

/**
 * Send notification to a topic
 */
async function sendNotificationToTopic(topic, title, body, data = {}) {
  const message = {
    notification: {
      title: title,
      body: body
    },
    data: {
      ...data,
      click_action: 'FLUTTER_NOTIFICATION_CLICK'
    },
    topic: topic
  };

  try {
    const response = await admin.messaging().send(message);
    console.log('Successfully sent notification:', response);
    return response;
  } catch (error) {
    console.log('Error sending notification:', error);
    throw error;
  }
}

/**
 * Send prayer notification with actual prayer time
 */
async function sendPrayerNotification(prayerKey, prayerName, prayerTime, cityName) {
  const formattedTime = formatTime(prayerTime);
  const title = `🕌 حان وقت صلاة ${prayerName}`;
  const body = `الساعة: ${formattedTime}\nالمدينة: ${cityName}`;
  
  await sendNotificationToTopic('prayer_notifications', title, body, {
    prayer: prayerKey,
    screen: 'prayer_times',
    time: prayerTime
  });
}

// ============================================
// MAIN FUNCTION: Check and send prayer notifications
// This runs every 5 minutes and sends notifications based on ACTUAL prayer times
// ============================================

/**
 * Main function: Check prayer times and send notifications
 * Runs every 5 minutes to catch actual prayer times
 */
exports.checkPrayerTimes = functions.pubsub
  .schedule('*/5 * * * *')
  .timeZone('Asia/Damascus')
  .onRun(async (context) => {
    console.log('Checking prayer times...');
    
    // Reset daily notifications at midnight
    resetDailyNotifications();
    
    // Fetch today's prayer times
    const prayerData = await fetchPrayerTimes();
    
    if (!prayerData.success) {
      console.log('Failed to fetch prayer times');
      return null;
    }
    
    const { timings, city } = prayerData;
    const prayers = [
      { key: 'Fajr', name: 'الفجر', time: timings.Fajr },
      { key: 'Sunrise', name: 'الشروق', time: timings.Sunrise },
      { key: 'Dhuhr', name: 'الظهر', time: timings.Dhuhr },
      { key: 'Asr', name: 'العصر', time: timings.Asr },
      { key: 'Maghrib', name: 'المغرب', time: timings.Maghrib },
      { key: 'Isha', name: 'العشاء', time: timings.Isha }
    ];
    
    // Check each prayer time
    for (const prayer of prayers) {
      if (shouldSendNotification(prayer.time, prayer.key)) {
        console.log(`Sending notification for ${prayer.name} at ${prayer.time}`);
        await sendPrayerNotification(prayer.key, prayer.name, prayer.time, city);
      }
    }
    
    console.log('Prayer times check completed');
    return null;
  });

// ============================================
// Scheduled Azkar Notifications (fixed times are OK for these)
// ============================================

/**
 * Morning Azkar - 6:00 AM
 */
exports.morningAzkarNotification = functions.pubsub
  .schedule('0 6 * * *')
  .timeZone('Asia/Damascus')
  .onRun(async (context) => {
    const azkar = getRandomAzkar(morningAzkar);
    const title = '🌅 أذكار الصباح';
    const body = azkar;
    
    await sendNotificationToTopic('azkar_notifications', title, body, {
      type: 'morning_azkar',
      screen: 'azkar'
    });
    
    console.log('Morning Azkar notification sent');
    return null;
  });

/**
 * Evening Azkar - 6:00 PM
 */
exports.eveningAzkarNotification = functions.pubsub
  .schedule('0 18 * * *')
  .timeZone('Asia/Damascus')
  .onRun(async (context) => {
    const azkar = getRandomAzkar(eveningAzkar);
    const title = '🌙 أذكار المساء';
    const body = azkar;
    
    await sendNotificationToTopic('azkar_notifications', title, body, {
      type: 'evening_azkar',
      screen: 'azkar'
    });
    
    console.log('Evening Azkar notification sent');
    return null;
  });

/**
 * Sleep Azkar - 10:00 PM
 */
exports.sleepAzkarNotification = functions.pubsub
  .schedule('0 22 * * *')
  .timeZone('Asia/Damascus')
  .onRun(async (context) => {
    const azkar = getRandomAzkar(sleepAzkar);
    const title = '💤 أذكار النوم';
    const body = azkar;
    
    await sendNotificationToTopic('azkar_notifications', title, body, {
      type: 'sleep_azkar',
      screen: 'azkar'
    });
    
    console.log('Sleep Azkar notification sent');
    return null;
  });

// ============================================
// HTTP Functions (for manual triggers)
// ============================================

/**
 * HTTP function to send test notification
 */
exports.sendTestNotification = functions.https.onCall(async (data, context) => {
  const title = data.title || '🎉 اختبار الإشعار';
  const body = data.body || 'إذا رأيت هذا الإشعار، إذاً الإشعارات تعمل! ✅';
  
  await sendNotificationToTopic('prayer_notifications', title, body, {
    type: 'test',
    screen: 'home'
  });
  
  return { success: true, message: 'Test notification sent' };
});

/**
 * HTTP function to get current prayer times
 */
exports.getPrayerTimes = functions.https.onCall(async (data, context) => {
  const cityIndex = data.cityIndex ? parseInt(data.cityIndex) : 0;
  const city = CITIES[cityIndex] || DEFAULT_CITY;
  
  const prayerData = await fetchPrayerTimes(city);
  
  if (prayerData.success) {
    return {
      success: true,
      city: prayerData.city,
      country: prayerData.country,
      timings: {
        Fajr: prayerData.timings.Fajr,
        Sunrise: prayerData.timings.Sunrise,
        Dhuhr: prayerData.timings.Dhuhr,
        Asr: prayerData.timings.Asr,
        Maghrib: prayerData.timings.Maghrib,
        Isha: prayerData.timings.Isha
      },
      date: prayerData.date
    };
  }
  
  return { success: false, error: prayerData.error };
});

/**
 * HTTP function to send prayer notification manually
 */
exports.sendPrayerNotification = functions.https.onCall(async (data, context) => {
  const prayerName = data.prayer || 'Fajr';
  const prayerNames = {
    Fajr: 'الفجر',
    Sunrise: 'الشروق',
    Dhuhr: 'الظهر',
    Asr: 'العصر',
    Maghrib: 'المغرب',
    Isha: 'العشاء'
  };
  
  const prayerData = await fetchPrayerTimes();
  let body = 'الله أكبر، الله أكبر... حي على الصلاة، حي على الفلاح';
  
  if (prayerData.success && prayerData.timings[prayerName]) {
    const time = formatTime(prayerData.timings[prayerName]);
    body = `حان وقت صلاة ${prayerNames[prayerName] || prayerName}\nالساعة: ${time}\nالمدينة: ${prayerData.city}`;
  }
  
  const title = `🕌 حان وقت صلاة ${prayerNames[prayerName] || prayerName}`;
  
  await sendNotificationToTopic('prayer_notifications', title, body, {
    prayer: prayerName,
    screen: 'prayer_times'
  });
  
  return { success: true, message: `${prayerName} notification sent` };
});

/**
 * HTTP function to force send all prayer notifications
 */
exports.sendAllPrayerNotifications = functions.https.onCall(async (data, context) => {
  const prayerData = await fetchPrayerTimes();
  
  if (!prayerData.success) {
    return { success: false, error: 'Failed to fetch prayer times' };
  }
  
  const { timings, city } = prayerData;
  const prayers = [
    { key: 'Fajr', name: 'الفجر', time: timings.Fajr },
    { key: 'Dhuhr', name: 'الظهر', time: timings.Dhuhr },
    { key: 'Asr', name: 'العصر', time: timings.Asr },
    { key: 'Maghrib', name: 'المغرب', time: timings.Maghrib },
    { key: 'Isha', name: 'العشاء', time: timings.Isha }
  ];
  
  for (const prayer of prayers) {
    await sendPrayerNotification(prayer.key, prayer.name, prayer.time, city);
  }
  
  return { success: true, message: 'All prayer notifications sent' };
});

/**
 * HTTP function to send azkar notification
 */
exports.sendAzkarNotification = functions.https.onCall(async (data, context) => {
  const type = data.type || 'morning';
  
  let azkarList;
  let title;
  
  switch (type) {
    case 'evening':
      azkarList = eveningAzkar;
      title = '🌙 أذكار المساء';
      break;
    case 'sleep':
      azkarList = sleepAzkar;
      title = '💤 أذكار النوم';
      break;
    default:
      azkarList = morningAzkar;
      title = '🌅 أذكار الصباح';
  }
  
  const azkar = getRandomAzkar(azkarList);
  
  await sendNotificationToTopic('azkar_notifications', title, azkar, {
    type: type,
    screen: 'azkar'
  });
  
  return { success: true, message: `${type} azkar notification sent` };
});

/**
 * HTTP function to broadcast message to all users
 */
exports.broadcast = functions.https.onCall(async (data, context) => {
  const title = data.title || 'دليلك';
  const body = data.body || 'رسالة عامة من إدارة التطبيق';
  const screen = data.screen || 'home';
  
  await sendNotificationToTopic('prayer_notifications', title, body, { screen });
  await sendNotificationToTopic('azkar_notifications', title, body, { screen });
  
  return { success: true, message: 'Broadcast sent to all users' };
});

// ============================================
// Firestore Triggers
// ============================================

/**
 * Function triggered when a user subscribes to notifications
 */
exports.onUserSubscription = functions.firestore
  .document('users/{userId}')
  .onCreate(async (snapshot, context) => {
    const userData = snapshot.data();
    
    if (userData.fcmToken) {
      const topics = userData.topics || ['prayer_notifications', 'azkar_notifications'];
      
      for (const topic of topics) {
        await admin.messaging().subscribeToTopic(userData.fcmToken, topic);
      }
      
      console.log(`User ${context.params.userId} subscribed to topics:`, topics);
    }
    
    return null;
  });

console.log('Firebase Cloud Functions loaded successfully - Dynamic Prayer Times Enabled');


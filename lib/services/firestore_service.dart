import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Collection references
  static CollectionReference usersCollection = _firestore.collection('users');
  static CollectionReference prayerTimesCollection = _firestore.collection('prayer_times');
  static CollectionReference azkarCollection = _firestore.collection('azkar');
  
  // Save user data to Firestore
  static Future<void> saveUserData({
    required String userId,
    required String fcmToken,
    String? city,
    double? latitude,
    double? longitude,
    List<String>? subscribedTopics,
  }) async {
    try {
      await usersCollection.doc(userId).set({
        'fcmToken': fcmToken,
        'city': city ?? '',
        'latitude': latitude ?? 0.0,
        'longitude': longitude ?? 0.0,
        'subscribedTopics': subscribedTopics ?? ['prayer_notifications', 'azkar_notifications'],
        'createdAt': FieldValue.serverTimestamp(),
        'lastActive': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      print('User data saved to Firestore');
    } catch (e) {
      print('Error saving user data: $e');
    }
  }
  
  // Update user location
  static Future<void> updateUserLocation({
    required String userId,
    required String city,
    required double latitude,
    required double longitude,
  }) async {
    try {
      await usersCollection.doc(userId).update({
        'city': city,
        'latitude': latitude,
        'longitude': longitude,
        'lastActive': FieldValue.serverTimestamp(),
      });
      
      print('User location updated');
    } catch (e) {
      print('Error updating user location: $e');
    }
  }
  
  // Update user subscription preferences
  static Future<void> updateUserSubscriptions({
    required String userId,
    required List<String> topics,
  }) async {
    try {
      await usersCollection.doc(userId).update({
        'subscribedTopics': topics,
        'lastActive': FieldValue.serverTimestamp(),
      });
      
      print('User subscriptions updated');
    } catch (e) {
      print('Error updating subscriptions: $e');
    }
  }
  
  // Get prayer times from Firestore
  static Future<Map<String, dynamic>?> getPrayerTimes(String city) async {
    try {
      DocumentSnapshot doc = await prayerTimesCollection.doc(city).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error getting prayer times: $e');
      return null;
    }
  }
  
  // Save prayer times to Firestore (admin only)
  static Future<void> savePrayerTimes({
    required String city,
    required Map<String, String> times,
  }) async {
    try {
      await prayerTimesCollection.doc(city).set({
        'times': times,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      print('Prayer times saved to Firestore');
    } catch (e) {
      print('Error saving prayer times: $e');
    }
  }
  
  // Get Azkar from Firestore
  static Future<List<dynamic>?> getAzkar(String category) async {
    try {
      DocumentSnapshot doc = await azkarCollection.doc(category).get();
      if (doc.exists) {
        return doc.data() as List<dynamic>;
      }
      return null;
    } catch (e) {
      print('Error getting azkar: $e');
      return null;
    }
  }
  
  // Check if user is subscribed
  static Future<bool> isUserSubscribed(String userId, String topic) async {
    try {
      DocumentSnapshot doc = await usersCollection.doc(userId).get();
      if (doc.exists) {
        List<dynamic> topics = doc.get('subscribedTopics') ?? [];
        return topics.contains(topic);
      }
      return false;
    } catch (e) {
      print('Error checking subscription: $e');
      return false;
    }
  }
  
  // Get device ID for user identification
  static Future<String> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    String? userId = prefs.getString('user_id');
    
    if (userId == null) {
      userId = DateTime.now().millisecondsSinceEpoch.toString();
      await prefs.setString('user_id', userId);
    }
    
    return userId;
  }
}


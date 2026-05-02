import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> init(String uid) async {
    // Request permission (iOS + Android 13+)
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Save FCM token to Firestore
    final token = await _fcm.getToken();
    if (token != null) await _saveToken(uid, token);

    // Refresh token listener
    _fcm.onTokenRefresh.listen((newToken) => _saveToken(uid, newToken));

    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      // TODO: Show local notification using flutter_local_notifications
      print('Foreground message: ${message.notification?.title}');
    });

    // Background tap
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      // TODO: Navigate to relevant chat screen
      print('Notification tapped: ${message.data}');
    });
  }

  Future<void> _saveToken(String uid, String token) async {
    await _db.collection('users').doc(uid).update({'fcmToken': token});
  }

  Future<void> removeToken(String uid) async {
    await _db.collection('users').doc(uid).update({'fcmToken': null});
    await _fcm.deleteToken();
  }
}

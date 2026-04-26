import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> initialize(String userId) async {
    // Request permissions (especially for iOS)
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      log('User granted notification permissions');
      
      // Get FCM Token
      String? token = await _fcm.getToken();
      if (token != null) {
        await _saveTokenToFirestore(userId, token);
      }

      // Listen for token refresh
      _fcm.onTokenRefresh.listen((newToken) {
        _saveTokenToFirestore(userId, newToken);
      });

      // Handle background messages
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        log('Foreground Message: ${message.notification?.title}');
        // You could show a local snackbar here
      });
    }
  }

  Future<void> _saveTokenToFirestore(String userId, String token) async {
    await _firestore.collection('users').doc(userId).set({
      'fcmToken': token,
      'lastTokenUpdate': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  void _handleMessage(RemoteMessage message) {
    // Logic to navigate or update UI based on message data
    log('Message clicked: ${message.data}');
  }

  Future<void> sendOrderUpdateNotification(String userId, String orderId, String status) async {
    // In a real app, this would be done via Cloud Functions
    // Here we'll log it to a collection that a Cloud Function would watch
    await _firestore.collection('notification_queue').add({
      'userId': userId,
      'title': 'Order Update',
      'body': 'Your order #$orderId is now $status',
      'data': {'orderId': orderId, 'type': 'order_update'},
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

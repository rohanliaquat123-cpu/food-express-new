import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_model.dart';
import '../core/widgets/global_alert_overlay.dart';

// Top-level background message handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  log("Handling a background message: ${message.messageId}");
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref);
});

final unreadNotificationsCountProvider = StreamProvider<int>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return Stream.value(0);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('notifications')
      .where('isRead', isEqualTo: false)
      .snapshots()
      .map((snapshot) => snapshot.docs.length);
});

final notificationsStreamProvider = StreamProvider<List<NotificationModel>>((
  ref,
) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('notifications')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromFirestore(doc))
            .toList(),
      );
});

class NotificationService {
  final Ref _ref;
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  NotificationService(this._ref);

  Future<void> initialize() async {
    // 1. Request permissions
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      log('User granted notification permissions');

      // 2. Initialize Local Notifications for Foreground
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings();

      const InitializationSettings initializationSettings =
          InitializationSettings(
            android: initializationSettingsAndroid,
            iOS: initializationSettingsIOS,
          );

      await _localNotifications.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (details) {
          log('Notification clicked: ${details.payload}');
          // Handle click logic here if needed
        },
      );

      // 3. Set up background handler
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // 4. Handle foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _showForegroundNotification(message);
        _saveNotificationToHistory(message);
        _showInAppAlert(message);
      });

      // 5. Handle app opened from notification
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpen);

      // 6. Get initial message if app was closed
      RemoteMessage? initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        _handleMessageOpen(initialMessage);
      }

      // 7. Update token
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String? token = await _fcm.getToken();
        if (token != null) {
          await _saveTokenToFirestore(user.uid, token);
        }
      }
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
            'high_importance_channel', // id
            'High Importance Notifications', // title
            importance: Importance.max,
            priority: Priority.high,
            showWhen: true,
            sound: RawResourceAndroidNotificationSound('notification'),
            playSound: true,
          );

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        iOS: DarwinNotificationDetails(
          presentSound: true,
          sound: 'notification.mp3',
        ),
      );

      await _localNotifications.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: platformChannelSpecifics,
        payload: message.data.toString(),
      );
    }
  }

  Future<void> _saveNotificationToHistory(RemoteMessage message) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final notification = message.notification;
    if (notification == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .add({
          'title': notification.title,
          'body': notification.body,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': message.data['type'] ?? 'orderUpdate',
          'data': message.data,
        });
  }

  Future<void> _showInAppAlert(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final alert = NotificationModel(
      id: message.messageId ?? DateTime.now().toString(),
      title: notification.title ?? 'New Update',
      body: notification.body ?? '',
      createdAt: DateTime.now(),
      isRead: false,
      type: _parseType(message.data['type']),
      data: message.data,
    );

    _ref.read(globalAlertProvider.notifier).state = alert;

    // Auto-dismiss after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      if (_ref.read(globalAlertProvider)?.id == alert.id) {
        _ref.read(globalAlertProvider.notifier).state = null;
      }
    });
  }

  NotificationType _parseType(String? type) {
    switch (type) {
      case 'orderUpdate':
        return NotificationType.orderUpdate;
      case 'allergyWarning':
        return NotificationType.allergyWarning;
      case 'promotion':
        return NotificationType.promotion;
      case 'reminder':
        return NotificationType.reminder;
      default:
        return NotificationType.orderUpdate;
    }
  }

  void _handleMessageOpen(RemoteMessage message) {
    log('App opened via notification: ${message.data}');

    // Get the global context (navigator key is better but for now we'll rely on the top screen)
    // In a real app, use a GlobalKey<NavigatorState>
    // For this simulation, we'll assume navigation is handled by the UI listening to notifications
  }

  Future<void> _saveTokenToFirestore(String userId, String token) async {
    await _firestore.collection('users').doc(userId).set({
      'fcmToken': token,
      'lastTokenUpdate': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> markAsRead(String notificationId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> markAllAsRead() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final batch = _firestore.batch();
    final notifications = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in notifications.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  // Convenience methods
  Future<void> sendOrderUpdateNotification(
    String userId,
    String orderId,
    String status,
  ) async {
    await simulateNotification(
      title: 'Order Update',
      body: 'Your order #$orderId is now $status',
      type: NotificationType.orderUpdate,
      data: {'orderId': orderId},
    );
  }

  Future<void> sendAllergyWarning(String userId, List<String> allergens) async {
    await simulateNotification(
      title: 'Allergy Warning ⚠️',
      body: 'Your order contains items with: ${allergens.join(', ')}',
      type: NotificationType.allergyWarning,
    );
  }

  // Simulation method for testing
  Future<void> simulateNotification({
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .add({
          'title': title,
          'body': body,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': type.name,
          'data': data,
        });
  }
}

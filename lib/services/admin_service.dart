import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../models/order_model.dart';

final adminServiceProvider = Provider<AdminService>((ref) {
  return AdminService(firestore: FirebaseFirestore.instance);
});

class AdminService {
  final FirebaseFirestore _firestore;

  AdminService({required FirebaseFirestore firestore}) : _firestore = firestore;

  // ─── User Management ───
  Stream<List<UserModel>> watchAllUsers() {
    return _firestore.collection('users').snapshots().map((snap) =>
        snap.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> updateUserStatus(String userId, {required bool isBanned}) async {
    await _firestore.collection('users').doc(userId).update({'isBanned': isBanned});
  }

  // ─── Order Monitoring ───
  Stream<List<OrderModel>> watchAllOrders() {
    return _firestore
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // ─── Analytics ───
  Future<Map<String, dynamic>> getSystemAnalytics() async {
    final usersSnap = await _firestore.collection('users').get();
    final ordersSnap = await _firestore
        .collection('orders')
        .where('status', isEqualTo: OrderStatus.delivered.name)
        .get();

    double totalRevenue = 0;
    for (var doc in ordersSnap.docs) {
      totalRevenue += (doc.data()['totalAmount'] ?? 0.0);
    }

    int totalCustomers = usersSnap.docs
        .where((doc) => doc.data()['role'] == UserRole.customer.name)
        .length;
    int totalRestaurants = usersSnap.docs
        .where((doc) => doc.data()['role'] == UserRole.restaurant.name)
        .length;
    int totalRiders = usersSnap.docs
        .where((doc) => doc.data()['role'] == UserRole.rider.name)
        .length;

    return {
      'totalUsers': usersSnap.docs.length,
      'totalCustomers': totalCustomers,
      'totalRestaurants': totalRestaurants,
      'totalRiders': totalRiders,
      'totalOrders': ordersSnap.docs.length,
      'totalRevenue': totalRevenue,
    };
  }

  // ─── Notifications ───
  Future<void> sendSystemNotification(String title, String body) async {
    // In a real app, this would trigger a Cloud Function or send FCM tokens
    // For this module, we'll log it to a global 'notifications' collection
    await _firestore.collection('system_notifications').add({
      'title': title,
      'body': body,
      'sentAt': FieldValue.serverTimestamp(),
    });
  }

  // ─── Activity Logs ───
  Future<void> logAdminAction(String adminId, String action) async {
    await _firestore.collection('admin_logs').add({
      'adminId': adminId,
      'action': action,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> watchAdminLogs() {
    return _firestore
        .collection('admin_logs')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.data()).toList());
  }
}

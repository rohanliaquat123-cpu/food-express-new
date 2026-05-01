import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_express/services/auth_service.dart';
import '../models/order_model.dart';
import 'notification_service.dart';
import 'dart:developer';

final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService(firestore: FirebaseFirestore.instance, ref: ref);
});

final restaurantOrdersProvider =
    StreamProvider.family<List<OrderModel>, String>((ref, restaurantId) {
      return ref
          .watch(orderServiceProvider)
          .watchRestaurantOrders(restaurantId);
    });

final availableOrdersProvider = StreamProvider<List<OrderModel>>((ref) {
  return ref.watch(orderServiceProvider).watchAvailableOrders();
});

final riderActiveOrdersProvider =
    StreamProvider.family<List<OrderModel>, String>((ref, riderId) {
      return ref.watch(orderServiceProvider).watchRiderOrders(riderId);
    });

final customerOrdersProvider = StreamProvider.family<List<OrderModel>, String>((
  ref,
  customerId,
) {
  return ref.watch(orderServiceProvider).watchCustomerOrders(customerId);
});

final latestActiveOrderProvider = StreamProvider<OrderModel?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);

  return ref.watch(orderServiceProvider).watchCustomerOrders(user.uid).map((
    orders,
  ) {
    final activeOrders = orders
        .where(
          (o) =>
              o.status != OrderStatus.delivered &&
              o.status != OrderStatus.cancelled,
        )
        .toList();
    return activeOrders.isEmpty ? null : activeOrders.first;
  });
});

class OrderService {
  final FirebaseFirestore _firestore;
  final Ref? _ref;

  OrderService({required FirebaseFirestore firestore, Ref? ref})
    : _firestore = firestore,
      _ref = ref;

  Stream<List<OrderModel>> watchRestaurantOrders(String restaurantId) {
    return _firestore
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Stream<List<OrderModel>> watchAvailableOrders() {
    return _firestore
        .collection('orders')
        .where(
          'status',
          whereIn: [
            OrderStatus.accepted.name,
            OrderStatus.preparing.name,
            OrderStatus.readyForPickup.name,
          ],
        )
        .where('riderId', isNull: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Stream<List<OrderModel>> watchRiderOrders(String riderId) {
    return _firestore
        .collection('orders')
        .where('riderId', isEqualTo: riderId)
        .where('status', isNotEqualTo: OrderStatus.delivered.name)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Stream<List<OrderModel>> watchCustomerOrders(String customerId) {
    return _firestore
        .collection('orders')
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<void> assignRiderToOrder(String orderId, String riderId) async {
    String? riderName;
    String? riderPhone;
    String? riderVehicle;
    String? riderPhotoUrl;

    try {
      final userDoc = await _firestore.collection('users').doc(riderId).get();
      final riderDoc = await _firestore.collection('riders').doc(riderId).get();

      if (userDoc.exists) {
        final userData = userDoc.data();
        riderName = userData?['name'];
        riderPhone = userData?['phoneNumber'] ?? userData?['phone'];
        riderPhotoUrl = userData?['photoUrl'] ?? userData?['avatarUrl'];
      }

      if (riderDoc.exists) {
        final riderData = riderDoc.data();
        final vehicleType = riderData?['vehicleType'] ?? 'Bike';
        final vehicleNumber = riderData?['vehicleNumber'] ?? '';
        riderVehicle = vehicleNumber.isNotEmpty ? '$vehicleType ($vehicleNumber)' : vehicleType;
        if (riderName == null) riderName = riderData?['name'];
        if (riderPhone == null) riderPhone = riderData?['phoneNumber'] ?? riderData?['phone'];
        if (riderPhotoUrl == null) riderPhotoUrl = riderData?['photoUrl'] ?? riderData?['avatarUrl'];
      }
    } catch (e) {
      log('Error fetching rider profile in assignRiderToOrder: $e');
    }

    // Default to generic rider info if fetching fails
    riderName ??= 'Professional Rider';
    riderPhone ??= '+1 555-0199';
    riderVehicle ??= 'Honda CG 125';

    await _firestore.collection('orders').doc(orderId).update({
      'riderId': riderId,
      'riderName': riderName,
      'riderPhone': riderPhone,
      'riderVehicle': riderVehicle,
      'riderPhotoUrl': riderPhotoUrl,
      'status': OrderStatus.outForDelivery.name,
    });
  }


  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    final updateData = {'status': status.name};
    if (status == OrderStatus.delivered) {
      updateData['deliveredAt'] = DateTime.now().toIso8601String();
    }
    await _firestore.collection('orders').doc(orderId).update(updateData);

    // Trigger notification
    if (_ref != null) {
      try {
        final orderDoc = await _firestore
            .collection('orders')
            .doc(orderId)
            .get();
        final customerId = orderDoc.data()?['customerId'];
        if (customerId != null) {
          await _ref!
              .read(notificationServiceProvider)
              .sendOrderUpdateNotification(
                customerId,
                orderId,
                status.name.replaceAll(RegExp(r'(?=[A-Z])'), ' ').toLowerCase(),
              );
        }
      } catch (e) {
        log('Error sending status notification: $e');
      }
    }
  }

  Future<void> updateOrder(String orderId, Map<String, dynamic> data) async {
    await _firestore.collection('orders').doc(orderId).update(data);
  }

  Future<Map<String, dynamic>> getRestaurantAnalytics(
    String restaurantId,
  ) async {
    final snapshot = await _firestore
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
        .where('status', isEqualTo: OrderStatus.delivered.name)
        .get();

    double totalEarnings = 0;
    int totalOrders = snapshot.docs.length;
    Map<String, Map<String, dynamic>> itemsMap = {};

    for (var doc in snapshot.docs) {
      final data = doc.data();
      totalEarnings += (data['totalAmount'] ?? 0.0);

      final items = data['items'] as List<dynamic>? ?? [];
      for (var item in items) {
        final name = item['name'] as String? ?? 'Unknown';
        final price = (item['price'] ?? 0.0) as double;
        final qty = (item['quantity'] ?? 1) as int;

        if (itemsMap.containsKey(name)) {
          itemsMap[name]!['count'] += qty;
          itemsMap[name]!['revenue'] += (price * qty);
        } else {
          itemsMap[name] = {
            'name': name,
            'count': qty,
            'revenue': (price * qty),
          };
        }
      }
    }

    final topItems = itemsMap.values.toList();
    topItems.sort((a, b) => b['count'].compareTo(a['count']));

    return {
      'totalEarnings': totalEarnings,
      'totalOrders': totalOrders,
      'topItems': topItems.take(5).toList(),
    };
  }

  Future<void> placeOrder(OrderModel order) async {
    await _firestore.collection('orders').doc(order.id).set(order.toMap());
  }
}

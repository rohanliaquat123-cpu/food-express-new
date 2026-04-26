import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order_model.dart';

final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService(firestore: FirebaseFirestore.instance);
});

final restaurantOrdersProvider = StreamProvider.family<List<OrderModel>, String>((ref, restaurantId) {
  return ref.watch(orderServiceProvider).watchRestaurantOrders(restaurantId);
});

final availableOrdersProvider = StreamProvider<List<OrderModel>>((ref) {
  return ref.watch(orderServiceProvider).watchAvailableOrders();
});

final riderActiveOrdersProvider = StreamProvider.family<List<OrderModel>, String>((ref, riderId) {
  return ref.watch(orderServiceProvider).watchRiderOrders(riderId);
});

class OrderService {
  final FirebaseFirestore _firestore;

  OrderService({required FirebaseFirestore firestore}) : _firestore = firestore;

  Stream<List<OrderModel>> watchRestaurantOrders(String restaurantId) {
    return _firestore
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Stream<List<OrderModel>> watchAvailableOrders() {
    return _firestore
        .collection('orders')
        .where('status', whereIn: [OrderStatus.accepted.name, OrderStatus.preparing.name, OrderStatus.readyForPickup.name])
        .where('riderId', isNull: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Stream<List<OrderModel>> watchRiderOrders(String riderId) {
    return _firestore
        .collection('orders')
        .where('riderId', isEqualTo: riderId)
        .where('status', isNotEqualTo: OrderStatus.delivered.name)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> assignRiderToOrder(String orderId, String riderId) async {
    await _firestore.collection('orders').doc(orderId).update({
      'riderId': riderId,
      'status': OrderStatus.accepted.name, // Rider accepted
    });
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    final updateData = {'status': status.name};
    if (status == OrderStatus.delivered) {
      updateData['deliveredAt'] = DateTime.now().toIso8601String();
    }
    await _firestore.collection('orders').doc(orderId).update(updateData);
  }

  Future<void> updateOrder(String orderId, Map<String, dynamic> data) async {
    await _firestore.collection('orders').doc(orderId).update(data);
  }

  Future<Map<String, dynamic>> getRestaurantAnalytics(String restaurantId) async {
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

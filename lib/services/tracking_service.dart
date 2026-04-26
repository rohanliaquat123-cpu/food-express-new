import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order_model.dart';

final trackingServiceProvider = Provider<TrackingService>((ref) {
  return TrackingService();
});

final orderStreamProvider = StreamProvider.family<OrderModel?, String>((ref, orderId) {
  return ref.watch(trackingServiceProvider).streamOrder(orderId);
});

class TrackingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream order updates in real-time
  Stream<OrderModel?> streamOrder(String orderId) {
    return _firestore
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        return OrderModel.fromMap(snapshot.data()!, snapshot.id);
      }
      return null;
    });
  }

  // Update rider location (to be called from rider app)
  Future<void> updateRiderLocation(String orderId, Position position) async {
    await _firestore.collection('orders').doc(orderId).update({
      'riderLatitude': position.latitude,
      'riderLongitude': position.longitude,
    });
  }

  // Update order status
  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': status.name,
      if (status == OrderStatus.delivered) 'deliveredAt': DateTime.now().toIso8601String(),
    });
  }

  // Update ETA
  Future<void> updateETA(String orderId, DateTime eta) async {
    await _firestore.collection('orders').doc(orderId).update({
      'estimatedDeliveryTime': eta.toIso8601String(),
    });
  }
}

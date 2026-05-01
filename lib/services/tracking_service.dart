import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../models/order_model.dart';

final trackingServiceProvider = Provider<TrackingService>((ref) {
  return TrackingService();
});

final orderStreamProvider = StreamProvider.family<OrderModel?, String>((ref, orderId) {
  return ref.watch(trackingServiceProvider).streamOrder(orderId);
});

final riderLocationStreamProvider = StreamProvider.family<Map<String, dynamic>?, String>((ref, orderId) {
  return ref.watch(trackingServiceProvider).streamRiderLocation(orderId);
});

class TrackingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<Position>? _positionSubscription;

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

  // Stream rider location from live_locations collection
  Stream<Map<String, dynamic>?> streamRiderLocation(String orderId) {
    return _firestore
        .collection('live_locations')
        .doc(orderId)
        .snapshots()
        .map((snapshot) => snapshot.data());
  }

  // Start tracking rider location and update to Firestore
  Future<void> startRiderLocationTracking(String orderId, String riderId) async {
    // 1. Request permissions if needed
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    // 2. Stop any existing tracking
    await stopRiderLocationTracking();

    LocationSettings locationSettings;
    if (defaultTargetPlatform == TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        forceLocationManager: true,
        intervalDuration: const Duration(seconds: 5),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        pauseLocationUpdatesAutomatically: true,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      );
    }

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position position) {
      _updateLocationInFirestore(orderId, riderId, position);
    });
  }

  // Stop tracking
  Future<void> stopRiderLocationTracking() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  // Update location in both orders and live_locations collections
  Future<void> _updateLocationInFirestore(String orderId, String riderId, Position position) async {
    final batch = _firestore.batch();

    // Update main order document for basic tracking
    batch.update(_firestore.collection('orders').doc(orderId), {
      'riderLatitude': position.latitude,
      'riderLongitude': position.longitude,
      'lastLocationUpdate': FieldValue.serverTimestamp(),
    });

    // Update live_locations for high-frequency tracking
    batch.set(_firestore.collection('live_locations').doc(orderId), {
      'riderId': riderId,
      'orderId': orderId,
      'latitude': position.latitude,
      'longitude': position.longitude,
      'heading': position.heading,
      'speed': position.speed,
      'timestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();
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

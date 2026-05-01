import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

class LocationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<Position>? _positionSubscription;

  /// Request permissions for location (Foreground + Background)
  Future<bool> requestPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    // For background location on Android 10+ and iOS, 
    // you might need to call requestTemporaryFullAccuracy or similar 
    // but standard permission usually suffices for "While in use".
    // For "Always", you need to handle specific OS prompts.
    
    return true;
  }

  /// Get the current position of the user
  Future<Position> getCurrentPosition() async {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  /// Start tracking rider location and update to Firestore
  /// [riderId]: The ID of the rider
  /// [orderId]: The current active order ID being delivered
  void startRiderLocationUpdates({
    required String riderId,
    String? orderId,
  }) {
    // Stop any existing subscription
    stopLocationUpdates();

    // Battery Optimization Best Practices:
    // 1. accuracy: LocationAccuracy.high is best for navigation but uses more battery.
    // 2. distanceFilter: Only update when the rider moves at least 10 meters.
    final LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update every 10 meters
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position position) {
      _updateLocationInFirestore(
        riderId: riderId,
        position: position,
        orderId: orderId,
      );
    }, onError: (error) {
      print('Location Stream Error: $error');
    });
  }

  /// Internal function to sync coordinates to Firestore
  Future<void> _updateLocationInFirestore({
    required String riderId,
    required Position position,
    String? orderId,
  }) async {
    try {
      await _firestore.collection('live_locations').doc(riderId).set({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'heading': position.heading,
        'speed': position.speed,
        'timestamp': FieldValue.serverTimestamp(),
        'orderId': orderId,
        'isActive': true,
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error updating live location: $e');
    }
  }

  /// Listen to a specific rider's location (for Customer app)
  Stream<DocumentSnapshot<Map<String, dynamic>>> getRiderLocationStream(String riderId) {
    return _firestore.collection('live_locations').doc(riderId).snapshots();
  }

  /// Stop tracking location
  void stopLocationUpdates() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  /// Set rider as inactive when they go offline
  Future<void> setRiderOffline(String riderId) async {
    await _firestore.collection('live_locations').doc(riderId).update({
      'isActive': false,
      'lastSeen': FieldValue.serverTimestamp(),
    });
    stopLocationUpdates();
  }
}

/* 
================================================================================
BACKGROUND LOCATION NOTES
================================================================================

ANDROID:
1. Add permissions to AndroidManifest.xml:
   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
   <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
   <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
2. If you need updates while the app is in background, you MUST use a 
   Foreground Service (using packages like flutter_foreground_task or 
   geolocator's AndroidSettings with foregroundServiceConfig).

IOS:
1. Add to Info.plist:
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>We need your location to track delivery progress.</string>
   <key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
   <string>We need background location to update customers on your progress even when the app is minimized.</string>
2. In Xcode, enable "Location updates" under "Background Modes".

BATTERY OPTIMIZATION:
- Use 'distanceFilter' (e.g. 10m-20m) so updates don't fire when stationary.
- Use 'LocationAccuracy.balanced' or 'medium' if high precision isn't critical.
- Use 'stopLocationUpdates()' immediately when a delivery is completed.
================================================================================
*/

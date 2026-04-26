import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final riderServiceProvider = Provider<RiderService>((ref) {
  return RiderService(firestore: FirebaseFirestore.instance);
});

class RiderService {
  final FirebaseFirestore _firestore;

  RiderService({required FirebaseFirestore firestore}) : _firestore = firestore;

  // Toggle rider online/offline status
  Future<void> toggleOnlineStatus(String userId, bool isOnline) async {
    await _firestore.collection('users').doc(userId).update({
      'isOnline': isOnline,
    });
    
    // Also update in riders collection if needed for quick queries
    await _firestore.collection('riders').doc(userId).update({
      'isOnline': isOnline,
    });
  }

  // Update current location in real-time
  Future<void> updateCurrentLocation(String userId, Position position) async {
    await _firestore.collection('users').doc(userId).update({
      'currentLatitude': position.latitude,
      'currentLongitude': position.longitude,
    });

    // Also update in riders collection
    await _firestore.collection('riders').doc(userId).update({
      'currentLatitude': position.latitude,
      'currentLongitude': position.longitude,
    });
  }
}

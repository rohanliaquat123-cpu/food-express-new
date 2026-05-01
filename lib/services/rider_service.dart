import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/rider_profile_model.dart';

final riderServiceProvider = Provider<RiderService>((ref) {
  return RiderService(firestore: FirebaseFirestore.instance);
});

final riderProfileProvider = FutureProvider.family<RiderProfile?, String>((ref, riderId) {
  return ref.watch(riderServiceProvider).getRiderProfile(riderId);
});

class RiderService {
  final FirebaseFirestore _firestore;

  RiderService({required FirebaseFirestore firestore}) : _firestore = firestore;

  // Toggle rider online/offline status
  Future<void> toggleOnlineStatus(String userId, bool isOnline) async {
    await _firestore.collection('users').doc(userId).update({
      'isOnline': isOnline,
    });
    
    // Also update in riders collection if needed for quick queries using set merge
    await _firestore.collection('riders').doc(userId).set({
      'isOnline': isOnline,
    }, SetOptions(merge: true));
  }

  // Update current location in real-time
  Future<void> updateCurrentLocation(String userId, Position position) async {
    await _firestore.collection('users').doc(userId).update({
      'currentLatitude': position.latitude,
      'currentLongitude': position.longitude,
    });

    // Also update in riders collection using set merge
    await _firestore.collection('riders').doc(userId).set({
      'currentLatitude': position.latitude,
      'currentLongitude': position.longitude,
    }, SetOptions(merge: true));
  }

  // Get combined rider profile
  Future<RiderProfile?> getRiderProfile(String riderId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(riderId).get();
      final riderDoc = await _firestore.collection('riders').doc(riderId).get();

      if (userDoc.exists && riderDoc.exists) {
        return RiderProfile.fromMap(
          userDoc.data()!,
          riderDoc.data()!,
          riderId,
        );
      }
    } catch (e) {
      print('Error fetching rider profile: $e');
    }
    return null;
  }
}

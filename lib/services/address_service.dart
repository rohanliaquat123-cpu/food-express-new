import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/address_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';

final addressServiceProvider = Provider<AddressService>((ref) {
  return AddressService();
});

class AddressService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get all addresses for a user
  Stream<List<AddressModel>> getAddressesStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return [];
      final user = UserModel.fromMap(doc.data()!, doc.id);
      return user.addresses;
    });
  }

  /// Add a new address
  Future<void> addAddress(String userId, AddressModel address) async {
    final userDoc = _firestore.collection('users').doc(userId);
    final doc = await userDoc.get();
    
    if (doc.exists) {
      final data = doc.data()!;
      final user = UserModel.fromMap(data, doc.id);
      
      List<AddressModel> addresses = List.from(user.addresses);
      
      // If this is the first address, make it default
      bool shouldBeDefault = address.isDefault || addresses.isEmpty;
      
      if (shouldBeDefault) {
        // Set all other addresses to not default
        addresses = addresses.map((a) => a.copyWith(isDefault: false)).toList();
      }
      
      addresses.add(address.copyWith(isDefault: shouldBeDefault));
      
      await userDoc.update({
        'addresses': addresses.map((a) => a.toMap()).toList(),
      });
    }
  }

  /// Update an existing address
  Future<void> updateAddress(String userId, AddressModel updatedAddress) async {
    final userDoc = _firestore.collection('users').doc(userId);
    final doc = await userDoc.get();
    
    if (doc.exists) {
      final user = UserModel.fromMap(doc.data()!, doc.id);
      
      List<AddressModel> addresses = user.addresses.map((a) {
        if (a.id == updatedAddress.id) {
          return updatedAddress;
        }
        // If the updated address is set to default, unset others
        if (updatedAddress.isDefault) {
          return a.copyWith(isDefault: false);
        }
        return a;
      }).toList();
      
      await userDoc.update({
        'addresses': addresses.map((a) => a.toMap()).toList(),
      });
    }
  }

  /// Delete an address
  Future<void> deleteAddress(String userId, String addressId) async {
    final userDoc = _firestore.collection('users').doc(userId);
    final doc = await userDoc.get();
    
    if (doc.exists) {
      final user = UserModel.fromMap(doc.data()!, doc.id);
      
      List<AddressModel> addresses = user.addresses.where((a) => a.id != addressId).toList();
      
      // If we deleted the default address, make the first remaining one default
      if (addresses.isNotEmpty && !addresses.any((a) => a.isDefault)) {
        addresses[0] = addresses[0].copyWith(isDefault: true);
      }
      
      await userDoc.update({
        'addresses': addresses.map((a) => a.toMap()).toList(),
      });
    }
  }

  /// Set an address as default
  Future<void> setDefaultAddress(String userId, String addressId) async {
    final userDoc = _firestore.collection('users').doc(userId);
    final doc = await userDoc.get();
    
    if (doc.exists) {
      final user = UserModel.fromMap(doc.data()!, doc.id);
      
      List<AddressModel> addresses = user.addresses.map((a) {
        return a.copyWith(isDefault: a.id == addressId);
      }).toList();
      
      await userDoc.update({
        'addresses': addresses.map((a) => a.toMap()).toList(),
      });
    }
  }
}

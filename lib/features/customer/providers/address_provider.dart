import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/address_model.dart';
import '../../../services/address_service.dart';
import '../../../services/auth_service.dart';

final userAddressesProvider = StreamProvider<List<AddressModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  
  return ref.watch(addressServiceProvider).getAddressesStream(user.uid);
});

final defaultAddressProvider = Provider<AddressModel?>((ref) {
  final addresses = ref.watch(userAddressesProvider).value ?? [];
  try {
    return addresses.firstWhere((a) => a.isDefault);
  } catch (_) {
    return addresses.isNotEmpty ? addresses.first : null;
  }
});

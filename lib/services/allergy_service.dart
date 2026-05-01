import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/menu_item_model.dart';
import '../features/customer/providers/cart_provider.dart';
import 'auth_service.dart';

final allergyServiceProvider = Provider((ref) => AllergyService());

final allergyConflictsProvider = Provider<List<String>>((ref) {
  final user = ref.watch(userStreamProvider).value;
  if (user == null) return [];
  
  final cartItems = ref.watch(cartProvider).items.map((i) => i.menuItem).toList();
  return AllergyService.getAllergyConflicts(cartItems, user.allergyInfo);
});

class AllergyService {
  /// Detects conflicts between cart items and user allergies.
  /// Returns a list of unique conflicting allergens.
  static List<String> getAllergyConflicts(List<MenuItem> cartItems, List<String> userAllergies) {
    if (userAllergies.isEmpty) return [];

    final normalizedUserAllergies = userAllergies
        .map((a) => a.trim().toLowerCase())
        .where((a) => a.isNotEmpty)
        .toSet();

    final conflicts = <String>{};

    for (var item in cartItems) {
      for (var allergen in item.allergens) {
        final normalizedAllergen = allergen.trim().toLowerCase();
        if (normalizedUserAllergies.contains(normalizedAllergen)) {
          conflicts.add(normalizedAllergen);
        }
      }
    }

    return conflicts.toList();
  }

  /// Normalizes a comma-separated string into a list of lowercase trimmed strings.
  static List<String> normalizeAllergies(String allergyString) {
    return allergyString
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toList();
  }
}

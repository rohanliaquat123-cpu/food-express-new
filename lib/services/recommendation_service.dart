import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/menu_item_model.dart';
import '../models/order_model.dart';

final recommendationServiceProvider = Provider<RecommendationService>((ref) {
  return RecommendationService(ref: ref);
});

class RecommendationService {
  final Ref _ref;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  RecommendationService({required Ref ref}) : _ref = ref;

  Future<List<MenuItem>> getRecommendations(String userId) async {
    try {
      // 1. Get past orders
      final ordersSnap = await _firestore
          .collection('orders')
          .where('customerId', isEqualTo: userId)
          .where('status', isEqualTo: OrderStatus.delivered.name)
          .limit(20)
          .get();

      if (ordersSnap.docs.isEmpty) {
        // Fallback: Recommend Best Sellers
        return _getBestSellers();
      }

      // 2. Analyze favorite categories
      Map<String, int> categoryFreq = {};
      for (var doc in ordersSnap.docs) {
        final orderItems = doc.data()['items'] as List<dynamic>? ?? [];
        for (var item in orderItems) {
          final category = item['category'] ?? 'Main';
          categoryFreq[category] = (categoryFreq[category] ?? 0) + 1;
        }
      }

      // 3. Find top category
      if (categoryFreq.isEmpty) return _getBestSellers();
      
      final sortedCategories = categoryFreq.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      final topCategory = sortedCategories.first.key;

      // 4. Fetch items from top category across all restaurants
      final itemsSnap = await _firestore
          .collectionGroup('menu_items') // Assuming menu items are in subcollections
          .where('category', isEqualTo: topCategory)
          .limit(10)
          .get();

      if (itemsSnap.docs.isEmpty) return _getBestSellers();

      return itemsSnap.docs
          .map((doc) => MenuItem.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      return _getBestSellers();
    }
  }

  Future<List<MenuItem>> _getBestSellers() async {
    final snap = await _firestore
        .collectionGroup('menu_items')
        .where('isBestSeller', isEqualTo: true)
        .limit(6)
        .get();

    return snap.docs
        .map((doc) => MenuItem.fromMap(doc.data(), doc.id))
        .toList();
  }
}

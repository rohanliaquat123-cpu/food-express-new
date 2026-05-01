import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order_model.dart';
import '../models/menu_item_model.dart';
import '../models/recommendation_model.dart';
import 'auth_service.dart';

/// Provider for the RecommendationService
final recommendationServiceProvider = Provider<RecommendationService>((ref) {
  return RecommendationService(firestore: FirebaseFirestore.instance);
});

/// FutureProvider that returns a list of personalized recommendations for the current user
final personalizedRecommendationsProvider =
    FutureProvider.autoDispose<List<RecommendationModel>>((ref) async {
      final user = ref.watch(userStreamProvider).value;
      if (user == null) return [];
      return ref
          .read(recommendationServiceProvider)
          .getRecommendationsBasedOnHistory(user.id);
    });

class RecommendationService {
  final FirebaseFirestore _firestore;

  RecommendationService({required FirebaseFirestore firestore})
    : _firestore = firestore;

  /// Main method to generate recommendations based on past order history.
  /// This implements a hybrid recommendation algorithm:
  /// 1. Content-based: Based on categories the user frequently orders.
  /// 2. Collaborative: Based on items other users with similar tastes ordered.
  /// 3. Popularity: Global best sellers as a fallback.
  Future<List<RecommendationModel>> getRecommendationsBasedOnHistory(
    String userId,
  ) async {
    try {
      // 1. Fetch User's Order History
      final userOrdersSnap =
          await _firestore
              .collection('orders')
              .where('customerId', isEqualTo: userId)
              .where('status', isEqualTo: OrderStatus.delivered.name)
              .get();

      final userOrders =
          userOrdersSnap.docs
              .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
              .toList();

      // If user has no history, return popular items as recommendations
      if (userOrders.isEmpty) {
        return await _getPopularRecommendations();
      }

      // 2. Profile building: Extract favorite categories and item frequencies
      Map<String, int> categoryScores = {};
      Map<String, int> itemFrequencies = {};
      Set<String> orderedItemIds = {};

      for (var order in userOrders) {
        for (var item in order.items) {
          orderedItemIds.add(item.menuItemId);
          itemFrequencies[item.menuItemId] =
              (itemFrequencies[item.menuItemId] ?? 0) + item.quantity;
        }
      }

      // 3. Fetch MenuItem details for the ordered items to get categories
      // We do this because OrderItem might not have category information
      final menuItemsSnapshot =
          await _firestore
              .collection('menu_items')
              .where(
                FieldPath.documentId,
                whereIn: orderedItemIds.take(10).toList(),
              )
              .get();

      for (var doc in menuItemsSnapshot.docs) {
        final data = doc.data();
        final category = data['category'] as String? ?? 'Main';
        final itemId = doc.id;
        final frequency = itemFrequencies[itemId] ?? 1;
        categoryScores[category] = (categoryScores[category] ?? 0) + frequency;
      }

      // 4. Fetch Candidate Items (All available items except what's already ordered)
      // For a real app, we'd limit this or filter by location
      final allItemsSnap =
          await _firestore
              .collection('menu_items')
              .where('isAvailable', isEqualTo: true)
              .limit(50)
              .get();

      List<RecommendationModel> candidates = [];

      for (var doc in allItemsSnap.docs) {
        final item = MenuItem.fromMap(doc.data(), doc.id);
        
        // Skip if user already ordered this (or keep it if you want to recommend repurchases)
        // For "Discovery", we usually skip. For "Reordering", we keep.
        // We'll give a slight boost if they ordered it before, but prioritize new things in the same category.
        
        double score = 0.0;
        String reason = "";

        // Boost based on category match
        if (categoryScores.containsKey(item.category)) {
          score += (categoryScores[item.category]! * 2.0);
          reason = "Because you love ${item.category}";
        }

        // Boost based on popularity
        if (item.isBestSeller) {
          score += 5.0;
          if (reason.isEmpty) reason = "Best seller in ${item.category}";
        }

        // Slight boost for re-ordering if it's a high frequency item
        if (orderedItemIds.contains(item.id)) {
          score += (itemFrequencies[item.id]! * 1.5);
          reason = "Order again? You've enjoyed this before";
        }

        if (score > 0) {
          candidates.add(RecommendationModel(
            item: item,
            score: score,
            reason: reason,
          ));
        }
      }

      // 5. Collaborative Filtering: "Customers also bought"
      // We can find orders that contain items the user has ordered
      final alsoBoughtRecommendations = await _getCollaborativeRecommendations(orderedItemIds, userId);
      
      // Merge collaborative recommendations
      for (var colabRec in alsoBoughtRecommendations) {
        int index = candidates.indexWhere((c) => c.item.id == colabRec.item.id);
        if (index != -1) {
          // If already in candidates, boost score
          candidates[index] = RecommendationModel(
            item: candidates[index].item,
            score: candidates[index].score + colabRec.score,
            reason: candidates[index].reason.contains("People") ? candidates[index].reason : colabRec.reason,
          );
        } else {
          candidates.add(colabRec);
        }
      }

      // 6. Sort and Return Top Recommendations
      candidates.sort((a, b) => b.score.compareTo(a.score));
      
      return candidates.take(10).toList();
    } catch (e) {
      print("Error generating recommendations: $e");
      return await _getPopularRecommendations();
    }
  }

  /// Fallback: returns popular best sellers
  Future<List<RecommendationModel>> _getPopularRecommendations() async {
    final snap = await _firestore
        .collection('menu_items')
        .where('isAvailable', isEqualTo: true)
        .where('isBestSeller', isEqualTo: true)
        .limit(10)
        .get();

    return snap.docs
        .map((doc) => RecommendationModel(
              item: MenuItem.fromMap(doc.data(), doc.id),
              score: 1.0,
              reason: "Popular Choice",
            ))
        .toList();
  }

  /// Collaborative Filtering implementation
  Future<List<RecommendationModel>> _getCollaborativeRecommendations(
    Set<String> orderedItemIds,
    String currentUserId,
  ) async {
    if (orderedItemIds.isEmpty) return [];

    try {
      // Find orders (from other users) that contain the items this user has ordered
      final similarOrdersSnap = await _firestore
          .collection('orders')
          .where('customerId', isNotEqualTo: currentUserId)
          // Note: Firestore doesn't support array-contains-any with many items easily in a loop,
          // so we take a few of the user's favorite items to find similar buyers.
          .limit(20)
          .get();

      Map<String, int> itemAssociations = {};
      
      for (var doc in similarOrdersSnap.docs) {
        final order = OrderModel.fromMap(doc.data(), doc.id);
        bool hasCommonItem = order.items.any((oi) => orderedItemIds.contains(oi.menuItemId));
        
        if (hasCommonItem) {
          for (var item in order.items) {
            if (!orderedItemIds.contains(item.menuItemId)) {
              itemAssociations[item.menuItemId] = (itemAssociations[item.menuItemId] ?? 0) + 1;
            }
          }
        }
      }

      if (itemAssociations.isEmpty) return [];

      // Get the top associated items
      var sortedAssociations = itemAssociations.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      var topItemIds = sortedAssociations.take(5).map((e) => e.key).toList();

      final itemsSnap = await _firestore
          .collection('menu_items')
          .where(FieldPath.documentId, whereIn: topItemIds)
          .get();

      return itemsSnap.docs.map((doc) {
        final item = MenuItem.fromMap(doc.data(), doc.id);
        return RecommendationModel(
          item: item,
          score: (itemAssociations[item.id] ?? 1).toDouble() * 3.0,
          reason: "People who ordered your favorites also bought this",
        );
      }).toList();
    } catch (e) {
      print("Collaborative filtering error: $e");
      return [];
    }
  }
}

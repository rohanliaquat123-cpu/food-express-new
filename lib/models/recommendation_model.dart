import 'menu_item_model.dart';

class RecommendationModel {
  final MenuItem item;
  final double score;
  final String reason; // e.g., "Based on your love for Burgers", "Popular near you"

  RecommendationModel({
    required this.item,
    required this.score,
    required this.reason,
  });

  Map<String, dynamic> toMap() {
    return {
      'item': item.toMap(),
      'score': score,
      'reason': reason,
    };
  }

  factory RecommendationModel.fromMenuItem(MenuItem item, double score, String reason) {
    return RecommendationModel(
      item: item,
      score: score,
      reason: reason,
    );
  }
}

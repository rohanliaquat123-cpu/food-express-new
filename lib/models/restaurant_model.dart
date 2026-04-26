import 'delivery_location_model.dart';

class Restaurant {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final DeliveryLocation location;
  final String? logoUrl;
  final String? bannerUrl;
  final double rating;
  final int reviewCount;
  final bool isOpen;
  final String cuisineType;
  final double deliveryFee;
  final int deliveryTimeMinutes; // e.g. 25 (min)
  final List<String> categories;

  Restaurant({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.location,
    this.logoUrl,
    this.bannerUrl,
    required this.rating,
    this.reviewCount = 0,
    required this.isOpen,
    this.cuisineType = 'General',
    this.deliveryFee = 0.0,
    this.deliveryTimeMinutes = 30,
    this.categories = const ['Main'],
  });

  factory Restaurant.fromMap(Map<String, dynamic> map, String id) {
    return Restaurant(
      id: id,
      ownerId: map['ownerId'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      location: DeliveryLocation.fromMap(
          (map['location'] as Map<String, dynamic>?) ?? {}),
      logoUrl: map['logoUrl'],
      bannerUrl: map['bannerUrl'],
      rating: (map['rating'] ?? 0.0).toDouble(),
      reviewCount: (map['reviewCount'] ?? 0).toInt(),
      isOpen: map['isOpen'] ?? false,
      cuisineType: map['cuisineType'] ?? 'General',
      deliveryFee: (map['deliveryFee'] ?? 0.0).toDouble(),
      deliveryTimeMinutes: (map['deliveryTimeMinutes'] ?? 30).toInt(),
      categories: List<String>.from(map['categories'] ?? ['Main']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'name': name,
      'description': description,
      'location': location.toMap(),
      'logoUrl': logoUrl,
      'bannerUrl': bannerUrl,
      'rating': rating,
      'reviewCount': reviewCount,
      'isOpen': isOpen,
      'cuisineType': cuisineType,
      'deliveryFee': deliveryFee,
      'deliveryTimeMinutes': deliveryTimeMinutes,
      'categories': categories,
    };
  }
}

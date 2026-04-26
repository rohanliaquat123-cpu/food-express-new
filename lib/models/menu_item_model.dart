class MenuItem {
  final String id;
  final String restaurantId;
  final String name;
  final String description;
  final double price;
  final String? imageUrl;
  final bool isAvailable;
  final List<String> ingredients;
  final List<String> allergens;
  final String category; // e.g. "Burgers", "Drinks", "Sides"
  final bool isBestSeller;
  final bool isVeg;

  MenuItem({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
    required this.isAvailable,
    this.ingredients = const [],
    this.allergens = const [],
    this.category = 'Main',
    this.isBestSeller = false,
    this.isVeg = false,
  });

  factory MenuItem.fromMap(Map<String, dynamic> map, String id) {
    return MenuItem(
      id: id,
      restaurantId: map['restaurantId'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      imageUrl: map['imageUrl'],
      isAvailable: map['isAvailable'] ?? true,
      ingredients: List<String>.from(map['ingredients'] ?? []),
      allergens: List<String>.from(map['allergens'] ?? []),
      category: map['category'] ?? 'Main',
      isBestSeller: map['isBestSeller'] ?? false,
      isVeg: map['isVeg'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'restaurantId': restaurantId,
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'isAvailable': isAvailable,
      'ingredients': ingredients,
      'allergens': allergens,
      'category': category,
      'isBestSeller': isBestSeller,
      'isVeg': isVeg,
    };
  }
}

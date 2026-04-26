import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_express/services/auth_service.dart';
import '../models/restaurant_model.dart';
import '../models/menu_item_model.dart';

// ─── Providers ───────────────────────────────────────────────────

final restaurantServiceProvider = Provider<RestaurantService>((ref) {
  return RestaurantService(firestore: FirebaseFirestore.instance);
});

final restaurantsStreamProvider = StreamProvider<List<Restaurant>>((ref) {
  return ref.watch(restaurantServiceProvider).watchAllRestaurants();
});

final menuItemsProvider = StreamProvider.family<List<MenuItem>, String>((
  ref,
  restaurantId,
) {
  return ref.watch(restaurantServiceProvider).watchMenuItems(restaurantId);
});

final myRestaurantProvider = StreamProvider<Restaurant?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);
  return ref.watch(restaurantServiceProvider).watchRestaurantByOwner(user.uid);
});

// ─── Service ─────────────────────────────────────────────────────

class RestaurantService {
  final FirebaseFirestore _firestore;

  RestaurantService({required FirebaseFirestore firestore})
    : _firestore = firestore;

  Stream<List<Restaurant>> watchAllRestaurants() {
    return _firestore
        .collection('restaurants')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => Restaurant.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Stream<Restaurant?> watchRestaurantByOwner(String ownerId) {
    return _firestore
        .collection('restaurants')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map(
          (snap) => snap.docs.isEmpty
              ? null
              : Restaurant.fromMap(snap.docs.first.data(), snap.docs.first.id),
        );
  }

  Stream<List<MenuItem>> watchMenuItems(String restaurantId) {
    return _firestore
        .collection('menu_items')
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => MenuItem.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<Restaurant?> getRestaurant(String id) async {
    final doc = await _firestore.collection('restaurants').doc(id).get();
    if (!doc.exists) return null;
    return Restaurant.fromMap(doc.data()!, doc.id);
  }

  Future<void> createRestaurant(Restaurant restaurant) async {
    await _firestore
        .collection('restaurants')
        .doc(restaurant.id)
        .set(restaurant.toMap());
  }

  Future<void> updateRestaurant(String id, Map<String, dynamic> data) async {
    await _firestore.collection('restaurants').doc(id).update(data);
  }

  // ─── Menu Management ───
  Future<void> addMenuItem(MenuItem item) async {
    await _firestore.collection('menu_items').doc().set(item.toMap());
  }

  Future<void> updateMenuItem(String id, Map<String, dynamic> data) async {
    await _firestore.collection('menu_items').doc(id).update(data);
  }

  Future<void> deleteMenuItem(String id) async {
    await _firestore.collection('menu_items').doc(id).delete();
  }

  // ─── Category Management ───
  Future<void> addCategory(String restaurantId, String category) async {
    await _firestore.collection('restaurants').doc(restaurantId).update({
      'categories': FieldValue.arrayUnion([category]),
    });
  }

  Future<void> removeCategory(String restaurantId, String category) async {
    await _firestore.collection('restaurants').doc(restaurantId).update({
      'categories': FieldValue.arrayRemove([category]),
    });
  }

  Future<void> updateCategories(String restaurantId, List<String> categories) async {
    await _firestore.collection('restaurants').doc(restaurantId).update({
      'categories': categories,
    });
  }

  // ─── Seed demo data for development ───
  Future<void> seedDemoData() async {
    final batch = _firestore.batch();

    final restaurantIds = [
      'rest_burger_palace',
      'rest_pizza_hub',
      'rest_desi_dhaba',
      'rest_chinese_wok',
    ];

    final restaurants = [
      {
        'ownerId': 'demo_owner_1',
        'name': 'Burger Palace',
        'description': 'Best smash burgers in town with crispy fries',
        'location': {
          'latitude': 24.8607,
          'longitude': 67.0011,
          'address': 'Saddar, Karachi',
        },
        'rating': 4.5,
        'reviewCount': 248,
        'isOpen': true,
        'cuisineType': 'Burgers',
        'deliveryFee': 49.0,
        'deliveryTimeMinutes': 20,
      },
      {
        'ownerId': 'demo_owner_2',
        'name': 'Pizza Hub',
        'description': 'Wood-fired Italian pizzas and pastas',
        'location': {
          'latitude': 24.8740,
          'longitude': 67.0324,
          'address': 'DHA, Karachi',
        },
        'rating': 4.3,
        'reviewCount': 185,
        'isOpen': true,
        'cuisineType': 'Pizza',
        'deliveryFee': 59.0,
        'deliveryTimeMinutes': 30,
      },
      {
        'ownerId': 'demo_owner_3',
        'name': 'Desi Dhaba',
        'description': 'Authentic desi curries, biryanis and BBQ',
        'location': {
          'latitude': 24.8910,
          'longitude': 67.0589,
          'address': 'Gulshan, Karachi',
        },
        'rating': 4.7,
        'reviewCount': 412,
        'isOpen': true,
        'cuisineType': 'Pakistani',
        'deliveryFee': 39.0,
        'deliveryTimeMinutes': 35,
      },
      {
        'ownerId': 'demo_owner_4',
        'name': 'Chinese Wok',
        'description': 'Sizzling Chinese food with authentic flavors',
        'location': {
          'latitude': 24.8620,
          'longitude': 67.0850,
          'address': 'Clifton, Karachi',
        },
        'rating': 4.1,
        'reviewCount': 97,
        'isOpen': false,
        'cuisineType': 'Chinese',
        'deliveryFee': 69.0,
        'deliveryTimeMinutes': 40,
      },
    ];

    for (int i = 0; i < restaurants.length; i++) {
      batch.set(
        _firestore.collection('restaurants').doc(restaurantIds[i]),
        restaurants[i],
      );
    }

    // Menu items
    final menuItems = [
      // Burger Palace items
      {
        'restaurantId': 'rest_burger_palace',
        'name': 'Smash Burger',
        'description':
            'Double smash patty, cheese, lettuce, tomato, special sauce',
        'price': 350.0,
        'category': 'Burgers',
        'isBestSeller': true,
        'isVeg': false,
        'isAvailable': true,
        'ingredients': ['beef patty', 'cheddar cheese', 'lettuce', 'tomato'],
        'allergens': ['gluten', 'dairy'],
      },
      {
        'restaurantId': 'rest_burger_palace',
        'name': 'Crispy Chicken Burger',
        'description': 'Golden fried chicken breast, coleslaw, pickles',
        'price': 300.0,
        'category': 'Burgers',
        'isBestSeller': false,
        'isVeg': false,
        'isAvailable': true,
        'ingredients': ['chicken breast', 'coleslaw', 'pickles', 'mayo'],
        'allergens': ['gluten', 'eggs'],
      },
      {
        'restaurantId': 'rest_burger_palace',
        'name': 'Loaded Fries',
        'description': 'Crispy fries topped with cheese sauce and jalapenos',
        'price': 180.0,
        'category': 'Sides',
        'isBestSeller': true,
        'isVeg': true,
        'isAvailable': true,
        'ingredients': ['potatoes', 'cheese sauce', 'jalapenos'],
        'allergens': ['dairy'],
      },
      {
        'restaurantId': 'rest_burger_palace',
        'name': 'Chocolate Shake',
        'description': 'Thick creamy chocolate milkshake',
        'price': 220.0,
        'category': 'Drinks',
        'isBestSeller': false,
        'isVeg': true,
        'isAvailable': true,
        'ingredients': ['milk', 'ice cream', 'chocolate'],
        'allergens': ['dairy'],
      },
      // Pizza Hub items
      {
        'restaurantId': 'rest_pizza_hub',
        'name': 'Margherita Pizza',
        'description': 'Classic tomato sauce, mozzarella, fresh basil',
        'price': 550.0,
        'category': 'Pizzas',
        'isBestSeller': false,
        'isVeg': true,
        'isAvailable': true,
        'ingredients': ['tomato sauce', 'mozzarella', 'basil'],
        'allergens': ['gluten', 'dairy'],
      },
      {
        'restaurantId': 'rest_pizza_hub',
        'name': 'BBQ Chicken Pizza',
        'description': 'BBQ sauce, grilled chicken, red onion, capsicum',
        'price': 720.0,
        'category': 'Pizzas',
        'isBestSeller': true,
        'isVeg': false,
        'isAvailable': true,
        'ingredients': ['bbq sauce', 'chicken', 'onion', 'capsicum'],
        'allergens': ['gluten', 'dairy'],
      },
      {
        'restaurantId': 'rest_pizza_hub',
        'name': 'Garlic Bread',
        'description': 'Toasted garlic bread with herb butter',
        'price': 180.0,
        'category': 'Sides',
        'isBestSeller': false,
        'isVeg': true,
        'isAvailable': true,
        'ingredients': ['bread', 'garlic', 'butter', 'herbs'],
        'allergens': ['gluten', 'dairy'],
      },
      // Desi Dhaba items
      {
        'restaurantId': 'rest_desi_dhaba',
        'name': 'Chicken Biryani',
        'description':
            'Aromatic basmati rice with spiced chicken, raita included',
        'price': 420.0,
        'category': 'Biryani',
        'isBestSeller': true,
        'isVeg': false,
        'isAvailable': true,
        'ingredients': ['basmati rice', 'chicken', 'spices', 'saffron'],
        'allergens': ['dairy'],
      },
      {
        'restaurantId': 'rest_desi_dhaba',
        'name': 'Karahi Gosht',
        'description': 'Slow-cooked mutton karahi in tomato gravy',
        'price': 680.0,
        'category': 'Karahi',
        'isBestSeller': true,
        'isVeg': false,
        'isAvailable': true,
        'ingredients': ['mutton', 'tomatoes', 'ginger', 'green chili'],
        'allergens': [],
      },
      {
        'restaurantId': 'rest_desi_dhaba',
        'name': 'Seekh Kebab (6 pcs)',
        'description': 'Minced beef seekh kebab with mint chutney',
        'price': 320.0,
        'category': 'BBQ',
        'isBestSeller': false,
        'isVeg': false,
        'isAvailable': true,
        'ingredients': ['beef mince', 'spices', 'herbs'],
        'allergens': [],
      },
      {
        'restaurantId': 'rest_desi_dhaba',
        'name': 'Lassi (Sweet)',
        'description': 'Chilled sweet yoghurt drink',
        'price': 120.0,
        'category': 'Drinks',
        'isBestSeller': false,
        'isVeg': true,
        'isAvailable': true,
        'ingredients': ['yoghurt', 'milk', 'sugar'],
        'allergens': ['dairy'],
      },
    ];

    for (int i = 0; i < menuItems.length; i++) {
      batch.set(
        _firestore.collection('menu_items').doc('menu_$i'),
        menuItems[i],
      );
    }

    await batch.commit();
  }
}

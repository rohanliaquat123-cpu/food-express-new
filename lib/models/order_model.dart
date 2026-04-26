import 'delivery_location_model.dart';

enum OrderStatus { pending, accepted, preparing, readyForPickup, outForDelivery, delivered, cancelled }

class OrderItem {
  final String menuItemId;
  final String name;
  final int quantity;
  final double price;
  final String? specialInstructions;

  OrderItem({
    required this.menuItemId,
    required this.name,
    required this.quantity,
    required this.price,
    this.specialInstructions,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      menuItemId: map['menuItemId'] ?? '',
      name: map['name'] ?? '',
      quantity: map['quantity']?.toInt() ?? 1,
      price: map['price']?.toDouble() ?? 0.0,
      specialInstructions: map['specialInstructions'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'menuItemId': menuItemId,
      'name': name,
      'quantity': quantity,
      'price': price,
      'specialInstructions': specialInstructions,
    };
  }
}

class OrderModel {
  final String id;
  final String customerId;
  final String restaurantId;
  final String? riderId;
  final List<OrderItem> items;
  final double totalAmount;
  final DeliveryLocation deliveryLocation;
  final OrderStatus status;
  final bool isScheduled;
  final DateTime? scheduledAt;
  final String? specialInstructions;
  final String? allergies;
  final DateTime createdAt;
  final DateTime? deliveredAt;
  final double? riderLatitude;
  final double? riderLongitude;
  final DateTime? estimatedDeliveryTime;
  final int? preparationTimeMinutes;

  OrderModel({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    this.riderId,
    required this.items,
    required this.totalAmount,
    required this.deliveryLocation,
    required this.status,
    this.isScheduled = false,
    this.scheduledAt,
    this.specialInstructions,
    this.allergies,
    required this.createdAt,
    this.deliveredAt,
    this.riderLatitude,
    this.riderLongitude,
    this.estimatedDeliveryTime,
    this.preparationTimeMinutes,
  });

  factory OrderModel.fromMap(Map<String, dynamic> map, String id) {
    return OrderModel(
      id: id,
      customerId: map['customerId'] ?? '',
      restaurantId: map['restaurantId'] ?? '',
      riderId: map['riderId'],
      items: List<OrderItem>.from(
        (map['items'] ?? []).map((item) => OrderItem.fromMap(item)),
      ),
      totalAmount: map['totalAmount']?.toDouble() ?? 0.0,
      deliveryLocation: DeliveryLocation.fromMap(map['deliveryLocation'] ?? {}),
      status: OrderStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => OrderStatus.pending,
      ),
      isScheduled: map['isScheduled'] ?? false,
      scheduledAt: map['scheduledAt'] != null 
          ? DateTime.parse(map['scheduledAt']) 
          : null,
      specialInstructions: map['specialInstructions'],
      allergies: map['allergies'],
      createdAt: map['createdAt'] != null 
          ? DateTime.parse(map['createdAt']) 
          : DateTime.now(),
      deliveredAt: map['deliveredAt'] != null 
          ? DateTime.parse(map['deliveredAt']) 
          : null,
      riderLatitude: map['riderLatitude']?.toDouble(),
      riderLongitude: map['riderLongitude']?.toDouble(),
      estimatedDeliveryTime: map['estimatedDeliveryTime'] != null
          ? DateTime.parse(map['estimatedDeliveryTime'])
          : null,
      preparationTimeMinutes: map['preparationTimeMinutes']?.toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customerId': customerId,
      'restaurantId': restaurantId,
      'riderId': riderId,
      'items': items.map((x) => x.toMap()).toList(),
      'totalAmount': totalAmount,
      'deliveryLocation': deliveryLocation.toMap(),
      'status': status.name,
      'isScheduled': isScheduled,
      'scheduledAt': scheduledAt?.toIso8601String(),
      'specialInstructions': specialInstructions,
      'allergies': allergies,
      'createdAt': createdAt.toIso8601String(),
      'deliveredAt': deliveredAt?.toIso8601String(),
      'riderLatitude': riderLatitude,
      'riderLongitude': riderLongitude,
      'estimatedDeliveryTime': estimatedDeliveryTime?.toIso8601String(),
      'preparationTimeMinutes': preparationTimeMinutes,
    };
  }
}

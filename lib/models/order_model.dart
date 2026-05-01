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
  final String? riderName;
  final String? riderPhone;
  final String? riderVehicle;
  final String? riderPhotoUrl;
  final String? estimatedArrival;
  final List<OrderItem> items;
  final double totalAmount;
  final DeliveryLocation deliveryLocation;
  final OrderStatus status;
  final bool isScheduled;
  final DateTime? scheduledAt;
  final String? specialInstructions;
  final String? allergies;
  final bool hasAllergyWarning;
  final List<String> conflictingAllergens;
  final DateTime createdAt;
  final DateTime? deliveredAt;
  final double? riderLatitude;
  final double? riderLongitude;
  final DateTime? lastLocationUpdate;
  final DateTime? estimatedDeliveryTime;
  final int? preparationTimeMinutes;
  final String paymentMethod;
  final String paymentStatus;
  final String? restaurantName;
  final String? restaurantLogoUrl;

  OrderModel({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    this.riderId,
    this.riderName,
    this.riderPhone,
    this.riderVehicle,
    this.riderPhotoUrl,
    this.estimatedArrival,
    required this.items,
    required this.totalAmount,
    required this.deliveryLocation,
    required this.status,
    this.isScheduled = false,
    this.scheduledAt,
    this.specialInstructions,
    this.allergies,
    this.hasAllergyWarning = false,
    this.conflictingAllergens = const [],
    required this.createdAt,
    this.deliveredAt,
    this.riderLatitude,
    this.riderLongitude,
    this.lastLocationUpdate,
    this.estimatedDeliveryTime,
    this.preparationTimeMinutes,
    required this.paymentMethod,
    required this.paymentStatus,
    this.restaurantName,
    this.restaurantLogoUrl,
  });

  factory OrderModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      if (value is String) return DateTime.tryParse(value);
      try {
        return (value as dynamic).toDate();
      } catch (_) {}
      return null;
    }

    return OrderModel(
      id: id,
      customerId: map['customerId'] ?? '',
      restaurantId: map['restaurantId'] ?? '',
      riderId: map['riderId'],
      riderName: map['riderName'],
      riderPhone: map['riderPhone'],
      riderVehicle: map['riderVehicle'],
      riderPhotoUrl: map['riderPhotoUrl'],
      estimatedArrival: map['estimatedArrival'],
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
      scheduledAt: parseDateTime(map['scheduledAt']),
      specialInstructions: map['specialInstructions'],
      allergies: map['allergies'],
      hasAllergyWarning: map['hasAllergyWarning'] ?? false,
      conflictingAllergens: List<String>.from(map['conflictingAllergens'] ?? []),
      createdAt: parseDateTime(map['createdAt']) ?? DateTime.now(),
      deliveredAt: parseDateTime(map['deliveredAt']),
      riderLatitude: map['riderLatitude']?.toDouble(),
      riderLongitude: map['riderLongitude']?.toDouble(),
      lastLocationUpdate: parseDateTime(map['lastLocationUpdate']),
      estimatedDeliveryTime: parseDateTime(map['estimatedDeliveryTime']),
      preparationTimeMinutes: map['preparationTimeMinutes']?.toInt(),
      paymentMethod: map['paymentMethod'] ?? 'COD',
      paymentStatus: map['paymentStatus'] ?? 'pending',
      restaurantName: map['restaurantName'],
      restaurantLogoUrl: map['restaurantLogoUrl'],
    );
  }

  OrderModel copyWith({
    String? id,
    String? customerId,
    String? restaurantId,
    String? riderId,
    String? riderName,
    String? riderPhone,
    String? riderVehicle,
    String? riderPhotoUrl,
    String? estimatedArrival,
    List<OrderItem>? items,
    double? totalAmount,
    DeliveryLocation? deliveryLocation,
    OrderStatus? status,
    bool? isScheduled,
    DateTime? scheduledAt,
    String? specialInstructions,
    String? allergies,
    bool? hasAllergyWarning,
    List<String>? conflictingAllergens,
    DateTime? createdAt,
    DateTime? deliveredAt,
    double? riderLatitude,
    double? riderLongitude,
    DateTime? lastLocationUpdate,
    DateTime? estimatedDeliveryTime,
    int? preparationTimeMinutes,
    String? paymentMethod,
    String? paymentStatus,
    String? restaurantName,
    String? restaurantLogoUrl,
  }) {
    return OrderModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      restaurantId: restaurantId ?? this.restaurantId,
      riderId: riderId ?? this.riderId,
      riderName: riderName ?? this.riderName,
      riderPhone: riderPhone ?? this.riderPhone,
      riderVehicle: riderVehicle ?? this.riderVehicle,
      riderPhotoUrl: riderPhotoUrl ?? this.riderPhotoUrl,
      estimatedArrival: estimatedArrival ?? this.estimatedArrival,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      deliveryLocation: deliveryLocation ?? this.deliveryLocation,
      status: status ?? this.status,
      isScheduled: isScheduled ?? this.isScheduled,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      allergies: allergies ?? this.allergies,
      hasAllergyWarning: hasAllergyWarning ?? this.hasAllergyWarning,
      conflictingAllergens: conflictingAllergens ?? this.conflictingAllergens,
      createdAt: createdAt ?? this.createdAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      riderLatitude: riderLatitude ?? this.riderLatitude,
      riderLongitude: riderLongitude ?? this.riderLongitude,
      lastLocationUpdate: lastLocationUpdate ?? this.lastLocationUpdate,
      estimatedDeliveryTime: estimatedDeliveryTime ?? this.estimatedDeliveryTime,
      preparationTimeMinutes: preparationTimeMinutes ?? this.preparationTimeMinutes,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      restaurantName: restaurantName ?? this.restaurantName,
      restaurantLogoUrl: restaurantLogoUrl ?? this.restaurantLogoUrl,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customerId': customerId,
      'restaurantId': restaurantId,
      'riderId': riderId,
      'riderName': riderName,
      'riderPhone': riderPhone,
      'riderVehicle': riderVehicle,
      'riderPhotoUrl': riderPhotoUrl,
      'estimatedArrival': estimatedArrival,
      'items': items.map((x) => x.toMap()).toList(),
      'totalAmount': totalAmount,
      'deliveryLocation': deliveryLocation.toMap(),
      'status': status.name,
      'isScheduled': isScheduled,
      'scheduledAt': scheduledAt?.toIso8601String(),
      'specialInstructions': specialInstructions,
      'allergies': allergies,
      'hasAllergyWarning': hasAllergyWarning,
      'conflictingAllergens': conflictingAllergens,
      'createdAt': createdAt.toIso8601String(),
      'deliveredAt': deliveredAt?.toIso8601String(),
      'riderLatitude': riderLatitude,
      'riderLongitude': riderLongitude,
      'lastLocationUpdate': lastLocationUpdate?.toIso8601String(),
      'estimatedDeliveryTime': estimatedDeliveryTime?.toIso8601String(),
      'preparationTimeMinutes': preparationTimeMinutes,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'restaurantName': restaurantName,
      'restaurantLogoUrl': restaurantLogoUrl,
    };
  }
}

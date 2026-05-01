import 'delivery_location_model.dart';

class AddressModel {
  final String id;
  final String label; // Home, Office, etc.
  final String fullAddress;
  final double? latitude;
  final double? longitude;
  final String phone;
  final bool isDefault;

  AddressModel({
    required this.id,
    required this.label,
    required this.fullAddress,
    this.latitude,
    this.longitude,
    required this.phone,
    this.isDefault = false,
  });

  factory AddressModel.fromMap(Map<String, dynamic> map, [String? id]) {
    return AddressModel(
      id: id ?? map['id'] ?? '',
      label: map['label'] ?? '',
      fullAddress: map['fullAddress'] ?? '',
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      phone: map['phone'] ?? '',
      isDefault: map['isDefault'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'fullAddress': fullAddress,
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone,
      'isDefault': isDefault,
    };
  }

  AddressModel copyWith({
    String? id,
    String? label,
    String? fullAddress,
    double? latitude,
    double? longitude,
    String? phone,
    bool? isDefault,
  }) {
    return AddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      fullAddress: fullAddress ?? this.fullAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      phone: phone ?? this.phone,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  DeliveryLocation toDeliveryLocation() {
    return DeliveryLocation(
      latitude: latitude ?? 0.0,
      longitude: longitude ?? 0.0,
      address: fullAddress,
    );
  }
}

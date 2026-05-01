class DeliveryLocation {
  final double latitude;
  final double longitude;
  final String? address;

  DeliveryLocation({
    required this.latitude,
    required this.longitude,
    this.address,
  });

  factory DeliveryLocation.fromMap(Map<String, dynamic> map) {
    return DeliveryLocation(
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      address: map['address'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
    };
  }

  DeliveryLocation copyWith({
    double? latitude,
    double? longitude,
    String? address,
  }) {
    return DeliveryLocation(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
    );
  }
}

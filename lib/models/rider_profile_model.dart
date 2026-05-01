class RiderProfile {
  final String id;
  final String name;
  final String? phoneNumber;
  final String vehicleType;
  final String vehicleNumber;
  final double rating;

  RiderProfile({
    required this.id,
    required this.name,
    this.phoneNumber,
    required this.vehicleType,
    required this.vehicleNumber,
    required this.rating,
  });

  factory RiderProfile.fromMap(Map<String, dynamic> userMap, Map<String, dynamic> riderMap, String id) {
    return RiderProfile(
      id: id,
      name: userMap['name'] ?? 'Rider',
      phoneNumber: userMap['phoneNumber'],
      vehicleType: riderMap['vehicleType'] ?? 'Bike',
      vehicleNumber: riderMap['vehicleNumber'] ?? '',
      rating: (riderMap['rating'] ?? 5.0).toDouble(),
    );
  }
}

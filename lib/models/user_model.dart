import 'delivery_location_model.dart';
import 'address_model.dart';

enum UserRole { customer, restaurant, rider, admin }

enum OnboardingUserStatus { none, pending, approved, rejected }

class UserModel {
  final String id;
  final String email;
  final String? phoneNumber;
  final String name;
  final UserRole role;
  final List<String> allergyInfo;
  final List<AddressModel> addresses;
  final OnboardingUserStatus onboardingStatus;
  final bool isOnline;
  final double? currentLatitude;
  final double? currentLongitude;
  final double totalEarnings;
  final bool isBanned;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.email,
    this.phoneNumber,
    required this.name,
    required this.role,
    this.allergyInfo = const [],
    this.addresses = const [],
    this.onboardingStatus = OnboardingUserStatus.none,
    this.isOnline = false,
    this.currentLatitude,
    this.currentLongitude,
    this.totalEarnings = 0.0,
    this.isBanned = false,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      id: id,
      email: map['email'] ?? '',
      phoneNumber: map['phoneNumber'],
      name: map['name'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => UserRole.customer,
      ),
      allergyInfo: List<String>.from(map['allergyInfo'] ?? []),
      addresses: (map['addresses'] as List<dynamic>?)
              ?.map((addr) => AddressModel.fromMap(addr as Map<String, dynamic>))
              .toList() ??
          [],
      onboardingStatus: OnboardingUserStatus.values.firstWhere(
        (e) => e.name == map['onboardingStatus'],
        orElse: () => OnboardingUserStatus.none,
      ),
      isOnline: map['isOnline'] ?? false,
      currentLatitude: map['currentLatitude']?.toDouble(),
      currentLongitude: map['currentLongitude']?.toDouble(),
      totalEarnings: map['totalEarnings']?.toDouble() ?? 0.0,
      isBanned: map['isBanned'] ?? false,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'phoneNumber': phoneNumber,
      'name': name,
      'role': role.name,
      'allergyInfo': allergyInfo,
      'addresses': addresses.map((addr) => addr.toMap()).toList(),
      'onboardingStatus': onboardingStatus.name,
      'isOnline': isOnline,
      'currentLatitude': currentLatitude,
      'currentLongitude': currentLongitude,
      'totalEarnings': totalEarnings,
      'isBanned': isBanned,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

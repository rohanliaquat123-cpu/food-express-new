enum OnboardingStatus { none, pending, approved, rejected }

class OnboardingApplication {
  final String id;
  final String userId;
  final String userEmail;
  final String userName;
  final String userRole; // 'restaurant' or 'rider'
  final OnboardingStatus status;

  // --- Restaurant-specific fields ---
  final String? restaurantName;
  final String? businessAddress;
  final String? ownerCnic;
  final String? restaurantLicenseNumber;
  final String? cuisineType;

  // --- Rider-specific fields ---
  final String? cnicNumber;
  final String? drivingLicenseNumber;
  final String? vehicleType;
  final String? vehicleRegistrationNumber;
  final String? vehicleColor;

  // --- KYC ---
  final bool kycVerified;

  // --- Timestamps ---
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy; // Admin UID
  final String? rejectionReason;

  OnboardingApplication({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.userName,
    required this.userRole,
    required this.status,
    this.restaurantName,
    this.businessAddress,
    this.ownerCnic,
    this.restaurantLicenseNumber,
    this.cuisineType,
    this.cnicNumber,
    this.drivingLicenseNumber,
    this.vehicleType,
    this.vehicleRegistrationNumber,
    this.vehicleColor,
    this.kycVerified = false,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.rejectionReason,
  });

  factory OnboardingApplication.fromMap(Map<String, dynamic> map, String id) {
    return OnboardingApplication(
      id: id,
      userId: map['userId'] ?? '',
      userEmail: map['userEmail'] ?? '',
      userName: map['userName'] ?? '',
      userRole: map['userRole'] ?? '',
      status: OnboardingStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => OnboardingStatus.pending,
      ),
      restaurantName: map['restaurantName'],
      businessAddress: map['businessAddress'],
      ownerCnic: map['ownerCnic'],
      restaurantLicenseNumber: map['restaurantLicenseNumber'],
      cuisineType: map['cuisineType'],
      cnicNumber: map['cnicNumber'],
      drivingLicenseNumber: map['drivingLicenseNumber'],
      vehicleType: map['vehicleType'],
      vehicleRegistrationNumber: map['vehicleRegistrationNumber'],
      vehicleColor: map['vehicleColor'],
      kycVerified: map['kycVerified'] ?? false,
      submittedAt: map['submittedAt'] != null
          ? DateTime.parse(map['submittedAt'])
          : DateTime.now(),
      reviewedAt: map['reviewedAt'] != null
          ? DateTime.parse(map['reviewedAt'])
          : null,
      reviewedBy: map['reviewedBy'],
      rejectionReason: map['rejectionReason'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userEmail': userEmail,
      'userName': userName,
      'userRole': userRole,
      'status': status.name,
      'restaurantName': restaurantName,
      'businessAddress': businessAddress,
      'ownerCnic': ownerCnic,
      'restaurantLicenseNumber': restaurantLicenseNumber,
      'cuisineType': cuisineType,
      'cnicNumber': cnicNumber,
      'drivingLicenseNumber': drivingLicenseNumber,
      'vehicleType': vehicleType,
      'vehicleRegistrationNumber': vehicleRegistrationNumber,
      'vehicleColor': vehicleColor,
      'kycVerified': kycVerified,
      'submittedAt': submittedAt.toIso8601String(),
      'reviewedAt': reviewedAt?.toIso8601String(),
      'reviewedBy': reviewedBy,
      'rejectionReason': rejectionReason,
    };
  }
}

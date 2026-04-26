import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/onboarding_application_model.dart';
import '../models/user_model.dart';

final onboardingServiceProvider = Provider<OnboardingService>((ref) {
  return OnboardingService(firestore: FirebaseFirestore.instance);
});

class OnboardingService {
  final FirebaseFirestore _firestore;

  OnboardingService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  CollectionReference get _applicationsRef =>
      _firestore.collection('onboarding_applications');

  // ─── Submit restaurant onboarding application ───
  Future<void> submitRestaurantApplication({
    required String userId,
    required String userEmail,
    required String userName,
    required String restaurantName,
    required String businessAddress,
    required String ownerCnic,
    required String restaurantLicenseNumber,
    required String cuisineType,
  }) async {
    final docRef = _applicationsRef.doc();
    final application = OnboardingApplication(
      id: docRef.id,
      userId: userId,
      userEmail: userEmail,
      userName: userName,
      userRole: 'restaurant',
      status: OnboardingStatus.pending,
      restaurantName: restaurantName,
      businessAddress: businessAddress,
      ownerCnic: ownerCnic,
      restaurantLicenseNumber: restaurantLicenseNumber,
      cuisineType: cuisineType,
      kycVerified: false,
      submittedAt: DateTime.now(),
    );

    await docRef.set(application.toMap());

    // Update user's onboardingStatus to 'pending'
    await _firestore.collection('users').doc(userId).update({
      'onboardingStatus': OnboardingUserStatus.pending.name,
    });
  }

  // ─── Submit rider onboarding application ───
  Future<void> submitRiderApplication({
    required String userId,
    required String userEmail,
    required String userName,
    required String cnicNumber,
    required String drivingLicenseNumber,
    required String vehicleType,
    required String vehicleRegistrationNumber,
    required String vehicleColor,
  }) async {
    final docRef = _applicationsRef.doc();
    final application = OnboardingApplication(
      id: docRef.id,
      userId: userId,
      userEmail: userEmail,
      userName: userName,
      userRole: 'rider',
      status: OnboardingStatus.pending,
      cnicNumber: cnicNumber,
      drivingLicenseNumber: drivingLicenseNumber,
      vehicleType: vehicleType,
      vehicleRegistrationNumber: vehicleRegistrationNumber,
      vehicleColor: vehicleColor,
      kycVerified: false,
      submittedAt: DateTime.now(),
    );

    await docRef.set(application.toMap());

    // Update user's onboardingStatus to 'pending'
    await _firestore.collection('users').doc(userId).update({
      'onboardingStatus': OnboardingUserStatus.pending.name,
    });
  }

  // ─── Get all pending applications (for admin) ───
  Stream<List<OnboardingApplication>> getPendingApplications() {
    return _applicationsRef
        .where('status', isEqualTo: OnboardingStatus.pending.name)
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => OnboardingApplication.fromMap(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  // ─── Get all applications (for admin) ───
  Stream<List<OnboardingApplication>> getAllApplications() {
    return _applicationsRef
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => OnboardingApplication.fromMap(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  // ─── Get application by userId ───
  Future<OnboardingApplication?> getApplicationByUserId(String userId) async {
    final snapshot = await _applicationsRef
        .where('userId', isEqualTo: userId)
        .orderBy('submittedAt', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return OnboardingApplication.fromMap(
        doc.data() as Map<String, dynamic>, doc.id);
  }

  // ─── Approve application ───
  Future<void> approveApplication({
    required String applicationId,
    required String userId,
    required String adminUid,
  }) async {
    // 1. Fetch application details
    final appDoc = await _applicationsRef.doc(applicationId).get();
    if (!appDoc.exists) throw Exception('Application not found');
    final application = OnboardingApplication.fromMap(
        appDoc.data() as Map<String, dynamic>, appDoc.id);

    // 2. Run KYC simulation
    final kycPassed = await simulateKycVerification();

    // 3. Update application status
    await _applicationsRef.doc(applicationId).update({
      'status': OnboardingStatus.approved.name,
      'kycVerified': kycPassed,
      'reviewedAt': DateTime.now().toIso8601String(),
      'reviewedBy': adminUid,
    });

    // 4. Update the user's onboardingStatus in users collection
    await _firestore.collection('users').doc(userId).update({
      'onboardingStatus': OnboardingUserStatus.approved.name,
    });

    // 5. Create the functional entity (Restaurant or Rider)
    if (application.userRole == 'restaurant') {
      await _firestore.collection('restaurants').doc(userId).set({
        'ownerId': userId,
        'name': application.restaurantName ?? 'New Restaurant',
        'description': 'Welcome to ${application.restaurantName}',
        'cuisineType': application.cuisineType ?? 'General',
        'isOpen': true,
        'rating': 5.0,
        'reviewCount': 0,
        'deliveryFee': 50.0,
        'deliveryTimeMinutes': 30,
        'categories': ['Main', 'Burgers', 'Drinks'],
        'location': {
          'address': application.businessAddress ?? '',
          'latitude': 24.8607, // Default Karachi lat
          'longitude': 67.0011, // Default Karachi lng
        },
      });
    } else if (application.userRole == 'rider') {
      await _firestore.collection('riders').doc(userId).set({
        'userId': userId,
        'status': 'available',
        'vehicleType': application.vehicleType ?? 'Bike',
        'vehicleNumber': application.vehicleRegistrationNumber ?? '',
        'rating': 5.0,
        'totalDeliveries': 0,
        'isOnline': false,
      });
    }
  }

  // ─── Reject application ───
  Future<void> rejectApplication({
    required String applicationId,
    required String userId,
    required String adminUid,
    required String reason,
  }) async {
    await _applicationsRef.doc(applicationId).update({
      'status': OnboardingStatus.rejected.name,
      'rejectionReason': reason,
      'reviewedAt': DateTime.now().toIso8601String(),
      'reviewedBy': adminUid,
    });

    // Update user's onboardingStatus
    await _firestore.collection('users').doc(userId).update({
      'onboardingStatus': OnboardingUserStatus.rejected.name,
    });
  }

  // ─── KYC Verification Simulation ───
  // Simulates a third-party KYC check with a 2-second delay.
  // In production, replace with actual KYC API call.
  Future<bool> simulateKycVerification() async {
    await Future.delayed(const Duration(seconds: 2));
    // Simulate: 90% approval rate
    return DateTime.now().millisecond % 10 != 0;
  }
}

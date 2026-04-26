import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/auth_service.dart';
import '../../../models/user_model.dart';
import '../../restaurant/screens/restaurant_home_screen.dart';
import '../../rider/screens/rider_home_screen.dart';
import 'login_screen.dart';

class PendingApprovalScreen extends ConsumerWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Proactively watch the user data stream
    final userAsync = ref.watch(userStreamProvider);

    userAsync.whenData((user) {
      if (user != null) {
        debugPrint('Current Onboarding Status: ${user.onboardingStatus}');
        if (user.onboardingStatus == OnboardingUserStatus.approved) {
          // Automatically navigate when approved
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              debugPrint('Account approved! Navigating to home screen...');
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) => user.role == UserRole.restaurant
                      ? const RestaurantHomeScreen()
                      : const RiderHomeScreen(),
                ),
                (route) => false,
              );
            }
          });
        }
      }
    });

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.amber[50],
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top,
                  size: 80,
                  color: Colors.amber,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Application Submitted!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your application is under review.\n\n'
                'Our admin team will verify your documents and KYC details. '
                'You will be notified once your account is approved.\n\n'
                'This usually takes 1-2 business days.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              // Debug Status Indicator
              userAsync.when(
                data: (user) => Column(
                  children: [
                    Text(
                      'Current Status: ${user?.onboardingStatus.name.toUpperCase() ?? 'UNKNOWN'}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: user?.onboardingStatus == OnboardingUserStatus.approved 
                            ? Colors.green 
                            : Colors.orange,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (user?.onboardingStatus != OnboardingUserStatus.approved)
                      TextButton.icon(
                        onPressed: () => ref.refresh(userStreamProvider),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Refresh Status', style: TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
                loading: () => const Column(
                  children: [
                    CircularProgressIndicator(strokeWidth: 2),
                    SizedBox(height: 8),
                    Text('Checking for updates...', style: TextStyle(fontSize: 12)),
                  ],
                ),
                error: (e, _) => Column(
                  children: [
                    Text('Error: $e', style: const TextStyle(fontSize: 12, color: Colors.red)),
                    TextButton(
                      onPressed: () => ref.refresh(userStreamProvider),
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(authServiceProvider).signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

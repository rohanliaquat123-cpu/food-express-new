import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/app_theme.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import 'login_screen.dart';
import 'restaurant_onboarding_screen.dart';
import 'rider_onboarding_screen.dart';
import 'pending_approval_screen.dart';
import '../../customer/screens/customer_home_screen.dart';
import '../../restaurant/screens/restaurant_home_screen.dart';
import '../../rider/screens/rider_home_screen.dart';
import '../../admin/screens/admin_home_screen.dart';

/// SplashScreen — shown only while Firebase Auth is restoring the session.
///
/// Strategy (no timer, no race condition):
///   • authStateProvider is a StreamProvider wrapping FirebaseAuth.authStateChanges().
///   • On first build the stream is still loading → show splash animation.
///   • As soon as the stream emits (user or null), navigate immediately.
///   • The stream always emits: either the restored user (persisted session)
///     or null (not logged in). We never get stuck.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    // Fallback Timer: if auth state doesn't resolve in 4 seconds, go to LoginScreen.
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && !_hasNavigated) {
        _navigate(context, const LoginScreen());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Watch the auth stream — triggers a rebuild when data arrives.
    final authAsync = ref.watch(authStateProvider);

    // As soon as we have a definite value (data or error), navigate.
    authAsync.whenData((firebaseUser) {
      if (_hasNavigated) return;

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!context.mounted || _hasNavigated) return;

        if (firebaseUser == null) {
          // Not logged in → Login screen
          _navigate(context, const LoginScreen());
          return;
        }

        // Logged in → resolve role + onboarding status from Firestore
        try {
          final authService = ref.read(authServiceProvider);
          final userModel = await authService.getUserData(firebaseUser.uid);
          if (!context.mounted || _hasNavigated) return;

          _navigate(
            context,
            userModel == null
                ? const LoginScreen()
                : _screenForUser(userModel),
          );
        } catch (_) {
          if (context.mounted && !_hasNavigated) {
            _navigate(context, const LoginScreen());
          }
        }
      });
    });

    // Handle error state (very rare — e.g. Firebase not initialized)
    if (authAsync.hasError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && !_hasNavigated) {
          _navigate(context, const LoginScreen());
        }
      });
    }

    // While loading → show branded splash UI
    return Scaffold(
      backgroundColor: AppColors.crimson,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated logo container
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Image.asset(
                  'assets/images/logo.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Food Express',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Delicious food, delivered fast',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppColors.white.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 60),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: AppColors.white,
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Navigate and clear the entire back stack so the user can't go back to splash.
  void _navigate(BuildContext context, Widget screen) {
    if (_hasNavigated) return;
    _hasNavigated = true;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => screen),
      (route) => false,
    );
  }

  /// Map a UserModel to the correct initial screen.
  Widget _screenForUser(UserModel? user) {
    if (user == null) return const LoginScreen();

    if (user.isBanned) {
      return const LoginScreen();
    }

    if (user.role == UserRole.customer) return const CustomerHomeScreen();
    if (user.role == UserRole.admin) return const AdminHomeScreen();

    if (user.role == UserRole.restaurant || user.role == UserRole.rider) {
      switch (user.onboardingStatus) {
        case OnboardingUserStatus.none:
        case OnboardingUserStatus.rejected:
          return user.role == UserRole.restaurant
              ? const RestaurantOnboardingScreen()
              : const RiderOnboardingScreen();
        case OnboardingUserStatus.pending:
          return const PendingApprovalScreen();
        case OnboardingUserStatus.approved:
          return user.role == UserRole.restaurant
              ? const RestaurantHomeScreen()
              : const RiderHomeScreen();
      }
    }

    return const LoginScreen();
  }
}

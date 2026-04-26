import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/app_theme.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import 'signup_screen.dart';
import 'restaurant_onboarding_screen.dart';
import 'rider_onboarding_screen.dart';
import 'pending_approval_screen.dart';
import '../../customer/screens/customer_home_screen.dart';
import '../../restaurant/screens/restaurant_home_screen.dart';
import '../../rider/screens/rider_home_screen.dart';
import '../../admin/screens/admin_home_screen.dart';
import '../../../utils/responsive_util.dart';
import '../../../utils/ui_helpers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ─── Core: sign in then resolve role → navigate ──────────────────
  void _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final authService = ref.read(authServiceProvider);

      // 1. Sign in with Firebase Auth
      final credential = await authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      // 2. Fetch Firestore user document to get role + onboardingStatus
      final userModel = await authService.getUserData(credential.user!.uid);

      if (!mounted) return;

      if (userModel == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account data not found. Please sign up again.'),
            backgroundColor: AppColors.crimson,
          ),
        );
        await authService.signOut();
        return;
      }

      if (userModel.isBanned) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your account has been banned. Contact support.'),
            backgroundColor: AppColors.crimson,
          ),
        );
        await authService.signOut();
        return;
      }

      // 3. Route based on role + onboarding status
      final screen = _resolveScreen(userModel);

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => screen),
        (route) => false, // Clear entire back stack
      );
    } catch (e) {
      if (mounted) {
        final msg = _friendlyError(e.toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.crimson),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── Resolve which screen to show after login ────────────────────
  Widget _resolveScreen(UserModel user) {
    // Customers and Admins go straight to their home
    if (user.role == UserRole.customer) return const CustomerHomeScreen();
    if (user.role == UserRole.admin) return const AdminHomeScreen();

    // Restaurant & Rider need onboarding approval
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

    // Fallback
    return const CustomerHomeScreen();
  }

  // ─── Convert Firebase error codes to friendly messages ───────────
  String _friendlyError(String raw) {
    if (raw.contains('user-not-found') ||
        raw.contains('wrong-password') ||
        raw.contains('invalid-credential')) {
      return 'Incorrect email or password.';
    }
    if (raw.contains('user-disabled')) return 'This account has been disabled.';
    if (raw.contains('too-many-requests')) {
      return 'Too many attempts. Try again later.';
    }
    if (raw.contains('network-request-failed')) {
      return 'No internet connection.';
    }
    return 'Login failed. Please try again.';
  }

  // ─── Password reset ───────────────────────────────────────────────
  void _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your email first, then tap Forgot Password.'),
        ),
      );
      return;
    }
    try {
      await ref.read(authServiceProvider).resetPassword(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset email sent! Check your inbox.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_friendlyError(e.toString()))));
      }
    }
  }

  // ─── Build ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: ResponsiveUtil.responsiveValue(
                  context,
                  mobile: double.infinity,
                  tablet: 500,
                  desktop: 450,
                ),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const SizedBox(height: 60),

                    // ─── Logo / Header ───
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.crimsonDark,
                            AppColors.crimsonLight,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.crimson.withValues(alpha: 0.35),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.fastfood,
                        color: AppColors.white,
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text('Welcome Back!', style: AppTextStyles.headingLarge),
                    const SizedBox(height: 6),
                    Text(
                      'Sign in to continue ordering',
                      style: AppTextStyles.bodySmall,
                    ),

                    const SizedBox(height: 40),

                    // ─── Email Field ───
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        prefixIcon: const Icon(
                          Icons.email_outlined,
                          color: AppColors.textMuted,
                        ),
                        filled: true,
                        fillColor: AppColors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.divider,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.divider,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.crimson,
                            width: 2,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Email is required';
                        }
                        if (!v.contains('@')) return 'Enter a valid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // ─── Password Field ───
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(
                          Icons.lock_outlined,
                          color: AppColors.textMuted,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                        filled: true,
                        fillColor: AppColors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.divider,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.divider,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.crimson,
                            width: 2,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Password is required';
                        }
                        if (v.length < 6) return 'At least 6 characters';
                        return null;
                      },
                    ),

                    // ─── Forgot Password ───
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _resetPassword,
                        child: Text(
                          'Forgot Password?',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.crimson,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // ─── Login Button ───
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.crimson,
                              ),
                            )
                          : ElevatedButton(
                              onPressed: _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.crimson,
                                foregroundColor: AppColors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 3,
                              ),
                              child: const Text(
                                'Login',
                                style: AppTextStyles.buttonText,
                              ),
                            ),
                    ),

                    const SizedBox(height: 24),

                    // ─── Sign Up Link ───
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Don't have an account?",
                          style: AppTextStyles.bodySmall,
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SignupScreen(),
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.only(left: 4),
                          ),
                          child: Text(
                            'Sign up',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.crimson,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

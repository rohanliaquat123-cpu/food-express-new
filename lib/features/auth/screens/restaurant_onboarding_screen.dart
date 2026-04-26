import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/auth_service.dart';
import '../../../services/onboarding_service.dart';
import 'pending_approval_screen.dart';

class RestaurantOnboardingScreen extends ConsumerStatefulWidget {
  const RestaurantOnboardingScreen({super.key});

  @override
  ConsumerState<RestaurantOnboardingScreen> createState() =>
      _RestaurantOnboardingScreenState();
}

class _RestaurantOnboardingScreenState
    extends ConsumerState<RestaurantOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _restaurantNameCtrl = TextEditingController();
  final _businessAddressCtrl = TextEditingController();
  final _ownerCnicCtrl = TextEditingController();
  final _licenseNumberCtrl = TextEditingController();
  final _cuisineTypeCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _restaurantNameCtrl.dispose();
    _businessAddressCtrl.dispose();
    _ownerCnicCtrl.dispose();
    _licenseNumberCtrl.dispose();
    _cuisineTypeCtrl.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authService = ref.read(authServiceProvider);
      final user = authService.currentUser!;
      final userData = await authService.getUserData(user.uid);

      await ref.read(onboardingServiceProvider).submitRestaurantApplication(
            userId: user.uid,
            userEmail: user.email ?? '',
            userName: userData?.name ?? '',
            restaurantName: _restaurantNameCtrl.text.trim(),
            businessAddress: _businessAddressCtrl.text.trim(),
            ownerCnic: _ownerCnicCtrl.text.trim(),
            restaurantLicenseNumber: _licenseNumberCtrl.text.trim(),
            cuisineType: _cuisineTypeCtrl.text.trim(),
          );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PendingApprovalScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Restaurant Onboarding'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.store, size: 64, color: Colors.deepOrange),
              const SizedBox(height: 8),
              const Text(
                'Register Your Restaurant',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Fill in your details below. Our team will review and approve your application.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 32),

              // Restaurant Name
              TextFormField(
                controller: _restaurantNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Restaurant Name',
                  prefixIcon: Icon(Icons.restaurant),
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Business Address
              TextFormField(
                controller: _businessAddressCtrl,
                decoration: const InputDecoration(
                  labelText: 'Business Address',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Owner CNIC
              TextFormField(
                controller: _ownerCnicCtrl,
                decoration: const InputDecoration(
                  labelText: 'Owner CNIC Number',
                  prefixIcon: Icon(Icons.badge),
                  hintText: 'XXXXX-XXXXXXX-X',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (v.replaceAll('-', '').length < 13) {
                    return 'Enter a valid 13-digit CNIC';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Restaurant License Number
              TextFormField(
                controller: _licenseNumberCtrl,
                decoration: const InputDecoration(
                  labelText: 'Restaurant License Number',
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Cuisine Type
              TextFormField(
                controller: _cuisineTypeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Cuisine Type',
                  prefixIcon: Icon(Icons.food_bank),
                  hintText: 'e.g. Pakistani, Chinese, Fast Food',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 32),

              // Submit button
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.send),
                      label: const Text('Submit Application'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(fontSize: 16),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

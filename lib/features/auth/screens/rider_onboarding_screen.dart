import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/auth_service.dart';
import '../../../services/onboarding_service.dart';
import 'pending_approval_screen.dart';

class RiderOnboardingScreen extends ConsumerStatefulWidget {
  const RiderOnboardingScreen({super.key});

  @override
  ConsumerState<RiderOnboardingScreen> createState() =>
      _RiderOnboardingScreenState();
}

class _RiderOnboardingScreenState extends ConsumerState<RiderOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cnicController = TextEditingController();
  final _licenseController = TextEditingController();
  final _vehicleRegController = TextEditingController();
  final _vehicleColorController = TextEditingController();
  String _vehicleType = 'Bike';
  bool _isLoading = false;

  @override
  void dispose() {
    _cnicController.dispose();
    _licenseController.dispose();
    _vehicleRegController.dispose();
    _vehicleColorController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final authService = ref.read(authServiceProvider);
      final user = authService.currentUser!;
      final userData = await authService.getUserData(user.uid);

      await ref
          .read(onboardingServiceProvider)
          .submitRiderApplication(
            userId: user.uid,
            userEmail: user.email ?? '',
            userName: userData?.name ?? '',
            cnicNumber: _cnicController.text.trim(),
            drivingLicenseNumber: _licenseController.text.trim(),
            vehicleType: _vehicleType,
            vehicleRegistrationNumber: _vehicleRegController.text.trim(),
            vehicleColor: _vehicleColorController.text.trim(),
          );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PendingApprovalScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Rider Registration',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Complete your KYC',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please provide the following details to start earning with Food Express.',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 32),
              _buildTextField(
                _cnicController,
                'CNIC Number',
                Icons.badge,
                'e.g. 42101-1234567-1',
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _licenseController,
                'Driving License Number',
                Icons.card_membership,
                'e.g. ABC12345',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _vehicleType,
                decoration: InputDecoration(
                  labelText: 'Vehicle Type',
                  prefixIcon: const Icon(Icons.directions_bike),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: ['Bike', 'Car', 'Cycle'].map((type) {
                  return DropdownMenuItem(value: type, child: Text(type));
                }).toList(),
                onChanged: (val) => setState(() => _vehicleType = val!),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _vehicleRegController,
                'Vehicle Registration Number',
                Icons.numbers,
                'e.g. KHI-1234',
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _vehicleColorController,
                'Vehicle Color',
                Icons.color_lens,
                'e.g. Red',
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Submit Application',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon,
    String hint,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (val) =>
          val == null || val.isEmpty ? 'This field is required' : null,
    );
  }
}

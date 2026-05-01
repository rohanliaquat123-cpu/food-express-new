import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/app_theme.dart';
import '../../../services/auth_service.dart';
import '../../../services/allergy_service.dart';

class AllergyInfoScreen extends ConsumerStatefulWidget {
  const AllergyInfoScreen({super.key});

  @override
  ConsumerState<AllergyInfoScreen> createState() => _AllergyInfoScreenState();
}

class _AllergyInfoScreenState extends ConsumerState<AllergyInfoScreen> {
  late TextEditingController _controller;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(userStreamProvider).value;
    _controller = TextEditingController(text: user?.allergyInfo.join(', ') ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveAllergies() async {
    final user = ref.read(userStreamProvider).value;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final allergies = AllergyService.normalizeAllergies(_controller.text);
      await ref.read(authServiceProvider).updateUserAllergies(user.id, allergies);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Allergies updated successfully')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Allergy Settings'),
        backgroundColor: AppColors.crimson,
        foregroundColor: AppColors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security_rounded, color: Colors.orange, size: 32),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stay Safe',
                          style: AppTextStyles.labelBold.copyWith(color: Colors.orange),
                        ),
                        Text(
                          'We will alert you if any item in your cart contains allergens you are sensitive to.',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text('Your Allergies', style: AppTextStyles.headingMedium),
            const SizedBox(height: 8),
            Text(
              'Enter allergies separated by commas',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g. nuts, dairy, gluten, eggs, shellfish',
                hintStyle: AppTextStyles.bodyLarge.copyWith(color: AppColors.textMuted.withValues(alpha: 0.5)),
                helperText: 'Separate multiple allergies with commas',
                fillColor: AppColors.white,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppColors.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppColors.divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.crimson, width: 2),
                ),
              ),
              style: AppTextStyles.bodyLarge,
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveAllergies,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.crimson,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  elevation: 4,
                  shadowColor: AppColors.crimson.withValues(alpha: 0.4),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: AppColors.white)
                    : const Text('Save Settings', style: AppTextStyles.buttonText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

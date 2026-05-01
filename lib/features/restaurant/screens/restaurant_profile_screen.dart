import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/restaurant_model.dart';
import '../../../services/restaurant_service.dart';
import '../../../core/app_theme.dart';

class RestaurantProfileScreen extends ConsumerWidget {
  final Restaurant restaurant;

  const RestaurantProfileScreen({super.key, required this.restaurant});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController(text: restaurant.name);
    final descCtrl = TextEditingController(text: restaurant.description);
    final cuisineCtrl = TextEditingController(text: restaurant.cuisineType);
    final addressCtrl = TextEditingController(
      text: restaurant.location.address,
    );

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Restaurant Profile'),
        backgroundColor: AppColors.crimson,
        foregroundColor: AppColors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: AppColors.crimson.withValues(alpha: 0.1),
                    backgroundImage: restaurant.logoUrl != null
                        ? NetworkImage(restaurant.logoUrl!)
                        : null,
                    child: restaurant.logoUrl == null
                        ? const Icon(
                            Icons.store,
                            size: 60,
                            color: AppColors.crimson,
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      backgroundColor: AppColors.crimson,
                      radius: 18,
                      child: IconButton(
                        icon: const Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: Colors.white,
                        ),
                        onPressed: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildTextField('Restaurant Name', nameCtrl),
            const SizedBox(height: 16),
            _buildTextField('Cuisine Type', cuisineCtrl),
            const SizedBox(height: 16),
            _buildTextField('Description', descCtrl, maxLines: 3),
            const SizedBox(height: 16),
            _buildTextField('Business Address', addressCtrl),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  await ref
                      .read(restaurantServiceProvider)
                      .updateRestaurant(restaurant.id, {
                        'name': nameCtrl.text.trim(),
                        'cuisineType': cuisineCtrl.text.trim(),
                        'description': descCtrl.text.trim(),
                        'location.address': addressCtrl.text.trim(),
                      });
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Profile updated successfully!'),
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.crimson,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Changes',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }
}

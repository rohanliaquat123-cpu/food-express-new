import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_express/models/delivery_location_model.dart';
import 'package:food_express/models/restaurant_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/restaurant_service.dart';
import '../../../core/app_theme.dart';
import 'menu_management_screen.dart';
import 'order_management_screen.dart';
import 'restaurant_analytics_screen.dart';
import 'restaurant_profile_screen.dart';

import '../../auth/screens/login_screen.dart';

class RestaurantHomeScreen extends ConsumerWidget {
  const RestaurantHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Listen for auth state changes to trigger navigation on logout
    ref.listen(authStateProvider, (previous, next) {
      if (next.value == null) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    });

    final restaurantAsync = ref.watch(myRestaurantProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Restaurant Dashboard'),
        backgroundColor: AppColors.crimson,
        foregroundColor: AppColors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      body: restaurantAsync.when(
        data: (restaurant) {
          if (restaurant == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.store_outlined,
                      size: 64,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Restaurant Profile Not Found',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your account is approved, but your restaurant profile needs to be initialized.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final user = ref.read(authStateProvider).value;
                        if (user != null) {
                          await ref
                              .read(restaurantServiceProvider)
                              .createRestaurant(
                                Restaurant(
                                  id: user.uid,
                                  ownerId: user.uid,
                                  name: 'My New Restaurant',
                                  description: 'Welcome to our restaurant!',
                                  location: DeliveryLocation(
                                    address: 'Update your address in profile',
                                    latitude: 24.8607,
                                    longitude: 67.0011,
                                  ),
                                  rating: 5.0,
                                  isOpen: true,
                                  categories: const [
                                    'Main',
                                    'Burgers',
                                    'Drinks',
                                  ],
                                ),
                              );
                        }
                      },
                      icon: const Icon(Icons.add_business),
                      label: const Text('Setup Restaurant Profile'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.crimson,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Welcome Section ───
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.crimson.withValues(alpha: 0.1),
                      child: const Icon(
                        Icons.store,
                        color: AppColors.crimson,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Welcome back,', style: AppTextStyles.bodySmall),
                          Text(
                            restaurant.name,
                            style: AppTextStyles.headingMedium,
                          ),
                        ],
                      ),
                    ),
                    _buildStatusToggle(ref, restaurant),
                  ],
                ),
                const SizedBox(height: 32),

                // ─── Stats Row ───
                Row(
                  children: [
                    _buildStatCard(
                      'Rating',
                      restaurant.rating.toString(),
                      Icons.star,
                      Colors.amber,
                    ),
                    const SizedBox(width: 16),
                    _buildStatCard(
                      'Reviews',
                      restaurant.reviewCount.toString(),
                      Icons.rate_review,
                      Colors.blue,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ─── Quick Actions ───
                Text('Management', style: AppTextStyles.headingSmall),
                const SizedBox(height: 16),

                _buildActionCard(
                  context,
                  title: 'Manage Menu',
                  subtitle: 'Add, edit or disable food items',
                  icon: Icons.restaurant_menu,
                  color: Colors.orange,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          MenuManagementScreen(restaurantId: restaurant.id),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                _buildActionCard(
                  context,
                  title: 'Orders',
                  subtitle: 'View and process active orders',
                  icon: Icons.receipt_long,
                  color: Colors.green,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          OrderManagementScreen(restaurantId: restaurant.id),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                _buildActionCard(
                  context,
                  title: 'Earnings & Reports',
                  subtitle: 'View your sales performance',
                  icon: Icons.analytics_outlined,
                  color: Colors.purple,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RestaurantAnalyticsScreen(
                        restaurantId: restaurant.id,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildActionCard(
                  context,
                  title: 'Restaurant Profile',
                  subtitle: 'Update business details and images',
                  icon: Icons.storefront,
                  color: Colors.blue,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          RestaurantProfileScreen(restaurant: restaurant),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildActionCard(
                  context,
                  title: 'Help & Support',
                  subtitle: 'Contact us for any issues',
                  icon: Icons.help_outline,
                  color: Colors.teal,
                  onTap: () {},
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildStatusToggle(WidgetRef ref, dynamic restaurant) {
    return Column(
      children: [
        Switch(
          value: restaurant.isOpen,
          activeThumbColor: AppColors.success,
          onChanged: (val) {
            ref.read(restaurantServiceProvider).updateRestaurant(
              restaurant.id,
              {'isOpen': val},
            );
          },
        ),
        Text(
          restaurant.isOpen ? 'OPEN' : 'CLOSED',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: restaurant.isOpen ? AppColors.success : AppColors.crimson,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

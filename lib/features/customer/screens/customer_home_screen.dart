import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_express/features/customer/screens/order_tracking_screen.dart';
import 'package:food_express/utils/ui_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../models/restaurant_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/restaurant_service.dart';
import '../../../services/order_service.dart';
import '../providers/cart_provider.dart';
import '../../../models/order_model.dart';
import 'restaurant_list_screen.dart';
import 'restaurant_detail_screen.dart';
import 'cart_screen.dart';
import 'voice_ordering_screen.dart';
import '../../profile/screens/allergy_info_screen.dart';
import '../../../services/recommendation_service.dart';
import '../../../models/menu_item_model.dart';
import '../../../models/recommendation_model.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../utils/responsive_util.dart';
import 'notifications_screen.dart';
import '../../../services/notification_service.dart';
import '../../../models/notification_model.dart';
import 'my_addresses_screen.dart';
import 'order_history_screen.dart';

import '../../auth/screens/login_screen.dart';

class CustomerHomeScreen extends ConsumerStatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  ConsumerState<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends ConsumerState<CustomerHomeScreen> {
  int _selectedIndex = 0;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize notification service
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).initialize();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Listen for auth state changes to trigger navigation on logout
    ref.listen(authStateProvider, (previous, next) {
      if (next.value == null) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    });

    final cartState = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _HomeTab(),
          RestaurantListScreen(),
          CartScreen(),
          _ProfileTab(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.crimson,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 12,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.search_outlined),
            activeIcon: Icon(Icons.search),
            label: 'Browse',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: cartState.totalItems > 0,
              label: Text(
                '${cartState.totalItems}',
                style: const TextStyle(fontSize: 10, color: Colors.white),
              ),
              backgroundColor: AppColors.crimson,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            activeIcon: const Icon(Icons.shopping_cart),
            label: 'Cart',
          ),
          BottomNavigationBarItem(
            icon: ref.watch(unreadNotificationsCountProvider).when(
                  data: (count) => Badge(
                    isLabelVisible: count > 0,
                    label: Text('$count'),
                    backgroundColor: AppColors.crimson,
                    child: const Icon(Icons.person_outlined),
                  ),
                  loading: () => const Icon(Icons.person_outlined),
                  error: (_, __) => const Icon(Icons.person_outlined),
                ),
            activeIcon: const Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => VoiceOrderingScreen()),
        ),
        backgroundColor: AppColors.crimson,
        child: const Icon(Icons.mic, color: Colors.white),
      ),
    );
  }
}

// ─── Home Tab ─────────────────────────────────────────────────────

class _HomeTab extends ConsumerWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantsAsync = ref.watch(restaurantsStreamProvider);

    return CustomScrollView(
      slivers: [
        // ─── Header ───
        SliverToBoxAdapter(child: _buildHeader(context, ref)),

        // ─── Search Bar ───
        SliverToBoxAdapter(child: _buildSearchBar(context)),

        // ─── Categories ───
        SliverToBoxAdapter(child: _buildCategoriesSection(context, ref)),

        // ─── AI Banner ───
        SliverToBoxAdapter(child: _buildAIBanner(context)),

        // ─── Track Order Banner (Real-time) ───
        SliverToBoxAdapter(
          child: ref.watch(latestActiveOrderProvider).when(
                data: (order) => order != null
                    ? _buildTrackOrderBanner(context, order)
                    : const SizedBox.shrink(),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
        ),

        // ─── Recommended for You ───
        SliverToBoxAdapter(child: _buildRecommendations(context, ref)),

        // ─── Popular Restaurants ───
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Popular Restaurants', style: AppTextStyles.headingMedium),
                GestureDetector(
                  onTap: () {},
                  child: Text(
                    'See all',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.crimson,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ─── Restaurant List ───
        restaurantsAsync.when(
          data: (restaurants) {
            if (restaurants.isEmpty) {
              return SliverToBoxAdapter(
                child: EmptyState(
                  title: 'No restaurants yet',
                  message: 'Seed demo data to get started',
                  action: ElevatedButton(
                    onPressed: () =>
                        ref.read(restaurantServiceProvider).seedDemoData(),
                    child: const Text('Load Demo Data'),
                  ),
                ),
              );
            }
            return SliverPadding(
              padding: EdgeInsets.symmetric(
                horizontal: ResponsiveUtil.responsiveValue(
                  context,
                  mobile: 20.0,
                  tablet: 40.0,
                  desktop: 100.0,
                ),
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _RestaurantCard(restaurant: restaurants[i]),
                  ),
                  childCount: restaurants.length,
                ),
              ),
            );
          },
          loading: () => const SliverFillRemaining(
            child: LoadingState(message: 'Finding best food for you...'),
          ),
          error: (e, s) => SliverFillRemaining(
            child: ErrorState(
              error: e.toString(),
              onRetry: () => ref.invalidate(restaurantsStreamProvider),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: UIHelpers.verticalLarge),
      ],
    );
  }

  Widget _buildRecommendations(BuildContext context, WidgetRef ref) {
    final recommendationsAsync = ref.watch(personalizedRecommendationsProvider);

    return recommendationsAsync.when(
      data: (recommendations) {
        if (recommendations.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    color: AppColors.crimson,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Personalized for You',
                    style: AppTextStyles.headingMedium,
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 220,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: recommendations.length,
                itemBuilder: (context, index) {
                  final rec = recommendations[index];
                  final item = rec.item;

                  return GestureDetector(
                    onTap: () async {
                      // Navigate to restaurant detail and scroll to item
                      final restaurant = await ref
                          .read(restaurantServiceProvider)
                          .getRestaurant(item.restaurantId);
                      if (restaurant != null && context.mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RestaurantDetailScreen(
                              restaurant: restaurant,
                              scrollToItemId: item.id,
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      width: 160,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: AppColors.blush,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(20),
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      _getEmoji(item.category),
                                      style: const TextStyle(fontSize: 44),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      item.isVeg
                                          ? Icons.eco
                                          : Icons.kebab_dining,
                                      size: 14,
                                      color: item.isVeg
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: AppTextStyles.labelBold.copyWith(
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  rec.reason,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.crimson,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Rs. ${item.price.toInt()}',
                                      style: AppTextStyles.labelBold.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.add_circle,
                                      color: AppColors.crimson,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
      loading: () => _buildRecommendationSkeleton(),
      error: (e, s) => const SizedBox.shrink(),
    );
  }

  Widget _buildRecommendationSkeleton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Container(
            width: 150,
            height: 20,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        SizedBox(
          height: 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 3,
            itemBuilder: (_, __) => Container(
              width: 160,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _getEmoji(String cat) {
    switch (cat.toLowerCase()) {
      case 'burgers':
        return '🍔';
      case 'pizzas':
        return '🍕';
      case 'sides':
        return '🍟';
      case 'drinks':
        return '🥤';
      default:
        return '🍱';
    }
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserDataProvider);
    final name = userAsync.value?.name ?? 'there';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.crimsonDark, AppColors.crimson],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Image.asset(
                'assets/images/logo.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, ${name.split(' ').first} 👋',
                  style: AppTextStyles.headingMedium.copyWith(
                    color: AppColors.white.withValues(alpha: 0.85),
                    fontSize: 14,
                  ),
                ),
                UIHelpers.verticalTiny,
                Text(
                  'What do you want\nto eat today?',
                  style: AppTextStyles.displayLarge.copyWith(
                    color: AppColors.white,
                    fontSize: 24,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            child: Stack(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.white,
                  ),
                ),
                ref.watch(unreadNotificationsCountProvider).when(
                      data: (count) => count > 0
                          ? Positioned(
                              right: 10,
                              top: 10,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: AppColors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.crimson,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RestaurantListScreen()),
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.crimson.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: AppColors.textMuted, size: 22),
            const SizedBox(width: 12),
            Text(
              'Search for restaurants, dishes...',
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesSection(BuildContext context, WidgetRef ref) {
    final categories = [
      {'label': 'Burgers', 'icon': '🍔'},
      {'label': 'Pizza', 'icon': '🍕'},
      {'label': 'Pakistani', 'icon': '🍛'},
      {'label': 'Chinese', 'icon': '🥡'},
      {'label': 'Drinks', 'icon': '🧃'},
      {'label': 'Desserts', 'icon': '🍰'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Text('Categories', style: AppTextStyles.headingMedium),
        ),
        SizedBox(
          height: 90,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemCount: categories.length,
            itemBuilder: (context, i) {
              final cat = categories[i];
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RestaurantListScreen(
                      filterCuisine: cat['label'] as String,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.blushMid),
                      ),
                      child: Center(
                        child: Text(
                          cat['icon'] as String,
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cat['label'] as String,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAIBanner(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const VoiceOrderingScreen()),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 24, 20, 0),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.crimsonDark, AppColors.crimsonLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.crimson.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        color: AppColors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Voice Ordering',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Order your favorites\nusing just your voice!',
                    style: AppTextStyles.headingSmall.copyWith(
                      color: AppColors.white,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Try Now',
                      style: AppTextStyles.labelBold.copyWith(
                        color: AppColors.crimson,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Text('🎤', style: TextStyle(fontSize: 60)),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackOrderBanner(BuildContext context, OrderModel order) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(orderId: order.id),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.crimson.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.crimson.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delivery_dining,
                color: AppColors.crimson,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.status == OrderStatus.outForDelivery
                        ? 'Rider is arriving!'
                        : 'Your order is being ${order.status.name}...',
                    style: AppTextStyles.labelBold.copyWith(fontSize: 14),
                  ),
                  Text(
                    'Tap to track your rider in real-time',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _buildAIBannerOld(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.crimsonDark, AppColors.crimsonLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.crimson.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: AppColors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'AI Recommendation',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Personalized picks\njust for you!',
                  style: AppTextStyles.headingSmall.copyWith(
                    color: AppColors.white,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Coming Soon',
                    style: AppTextStyles.labelBold.copyWith(
                      color: AppColors.crimson,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Text('🤖', style: TextStyle(fontSize: 60)),
        ],
      ),
    );
  }
}

// ─── Restaurant Card ──────────────────────────────────────────────

class _RestaurantCard extends ConsumerWidget {
  final Restaurant restaurant;
  const _RestaurantCard({required this.restaurant});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RestaurantDetailScreen(restaurant: restaurant),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.crimson.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: Stack(
                children: [
                  Container(
                    height: 140,
                    color: AppColors.blush,
                    child: Center(
                      child: Text(
                        _cuisineEmoji(restaurant.cuisineType),
                        style: const TextStyle(fontSize: 72),
                      ),
                    ),
                  ),
                  // Open/Closed badge
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: restaurant.isOpen
                            ? AppColors.success
                            : Colors.grey[600],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        restaurant.isOpen ? 'Open' : 'Closed',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          restaurant.name,
                          style: AppTextStyles.headingSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.crimson,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              color: AppColors.star,
                              size: 13,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              restaurant.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    restaurant.cuisineType,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.crimson,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${restaurant.deliveryTimeMinutes} min',
                        style: AppTextStyles.bodySmall,
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.delivery_dining,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        restaurant.deliveryFee == 0
                            ? 'Free delivery'
                            : 'Rs. ${restaurant.deliveryFee.toStringAsFixed(0)}',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _cuisineEmoji(String cuisine) {
    switch (cuisine.toLowerCase()) {
      case 'burgers':
        return '🍔';
      case 'pizza':
        return '🍕';
      case 'pakistani':
        return '🍛';
      case 'chinese':
        return '🥡';
      case 'drinks':
        return '🧃';
      default:
        return '🍽️';
    }
  }
}

// ─── Profile Tab ──────────────────────────────────────────────────

class _ProfileTab extends ConsumerWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserDataProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.crimsonDark, AppColors.crimsonLight],
                  ),
                  borderRadius: BorderRadius.circular(45),
                ),
                child: const Icon(
                  Icons.person,
                  color: AppColors.white,
                  size: 48,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                userAsync.value?.name ?? 'Loading...',
                style: AppTextStyles.headingMedium,
              ),
              const SizedBox(height: 4),
              Text(
                userAsync.value?.email ?? '',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: 32),
              _profileTile(Icons.shopping_bag_outlined, 'My Orders', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
                );
              }),
              _profileTile(Icons.notifications_active_outlined, 'Notifications', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                );
              }),
              _profileTile(Icons.location_on_outlined, 'My Addresses', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyAddressesScreen()),
                );
              }),
              _profileTile(Icons.no_food_outlined, 'Allergy Info', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AllergyInfoScreen()),
                );
              }),
              _profileTile(Icons.payment_outlined, 'Payment Methods', () {}),
              _profileTile(Icons.settings_outlined, 'Settings', () {}),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => ref.read(authServiceProvider).signOut(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign Out'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileTile(IconData icon, String label, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.crimson.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.blush,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.crimson, size: 20),
        ),
        title: Text(label, style: AppTextStyles.labelBold),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/app_theme.dart';
import '../../../models/order_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/order_service.dart';
import '../../../services/restaurant_service.dart';
import '../providers/cart_provider.dart';
import 'order_tracking_screen.dart';
import 'order_details_screen.dart';
import 'restaurant_detail_screen.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/empty_state.dart';

class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserDataProvider).value;
    if (user == null) return const Scaffold(body: Center(child: Text('Please login')));

    final ordersAsync = ref.watch(customerOrdersProvider(user.id));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.scaffold,
        appBar: AppBar(
          title: const Text('My Orders'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Active'),
              Tab(text: 'History'),
            ],
            indicatorColor: AppColors.crimson,
            labelColor: AppColors.crimson,
            unselectedLabelColor: AppColors.textMuted,
            indicatorSize: TabBarIndicatorSize.label,
          ),
        ),
        body: ordersAsync.when(
          data: (orders) {
            final activeOrders = orders
                .where((o) => 
                    o.status != OrderStatus.delivered && 
                    o.status != OrderStatus.cancelled)
                .toList();
            final pastOrders = orders
                .where((o) => 
                    o.status == OrderStatus.delivered || 
                    o.status == OrderStatus.cancelled)
                .toList();

            return TabBarView(
              children: [
                _OrderList(orders: activeOrders, isActive: true),
                _OrderList(orders: pastOrders, isActive: false),
              ],
            );
          },
          loading: () => const LoadingState(message: 'Fetching your orders...'),
          error: (e, s) => ErrorState(
            error: e.toString(),
            onRetry: () => ref.invalidate(customerOrdersProvider(user.id)),
          ),
        ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<OrderModel> orders;
  final bool isActive;

  const _OrderList({required this.orders, required this.isActive});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return EmptyState(
        title: isActive ? 'No active orders' : 'No order history',
        message: isActive 
            ? 'Order something delicious to see it here!' 
            : 'Your past orders will appear here',
        icon: isActive ? '🛍️' : '📜',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) => _OrderCard(order: orders[index], isActive: isActive),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final OrderModel order;
  final bool isActive;

  const _OrderCard({required this.order, required this.isActive});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailsScreen(orderId: order.id)),
        ),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: order.restaurantLogoUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(order.restaurantLogoUrl!, fit: BoxFit.cover),
                          )
                        : const Icon(Icons.restaurant, color: AppColors.crimson),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                order.restaurantName ?? 'Restaurant',
                                style: AppTextStyles.labelBold.copyWith(fontSize: 16),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            _buildStatusBadge(order.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Order #${order.id.length >= 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase()}',
                          style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('MMM dd, yyyy • hh:mm a').format(order.createdAt),
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${order.items.length} items • Rs. ${order.totalAmount.toInt()}',
                    style: AppTextStyles.labelBold,
                  ),
                  if (isActive)
                    ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderTrackingScreen(orderId: order.id),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        minimumSize: Size.zero,
                        backgroundColor: AppColors.crimson,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Track Order', style: TextStyle(fontSize: 12)),
                    )
                  else
                    OutlinedButton(
                      onPressed: () => _handleReorder(context, ref),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        minimumSize: Size.zero,
                        side: const BorderSide(color: AppColors.crimson),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text(
                        'Reorder',
                        style: TextStyle(fontSize: 12, color: AppColors.crimson),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(OrderStatus status) {
    Color color;
    switch (status) {
      case OrderStatus.pending: color = Colors.orange; break;
      case OrderStatus.accepted: color = Colors.blue; break;
      case OrderStatus.preparing: color = Colors.purple; break;
      case OrderStatus.readyForPickup: color = Colors.teal; break;
      case OrderStatus.outForDelivery: color = Colors.indigo; break;
      case OrderStatus.delivered: color = Colors.green; break;
      case OrderStatus.cancelled: color = Colors.red; break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _handleReorder(BuildContext context, WidgetRef ref) async {
    // 1. Fetch restaurant and items to ensure they still exist and are available
    final restaurant = await ref.read(restaurantServiceProvider).getRestaurant(order.restaurantId);
    if (restaurant == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This restaurant is no longer available')),
        );
      }
      return;
    }

    // 2. Fetch all menu items for this restaurant
    final menuItems = await ref.read(restaurantServiceProvider).watchMenuItems(order.restaurantId).first;
    
    // 3. Clear cart and add items
    final cart = ref.read(cartProvider.notifier);
    cart.clearCart();

    int addedCount = 0;
    for (var orderItem in order.items) {
      final menuItem = menuItems.where((m) => m.id == orderItem.menuItemId).firstOrNull;
      if (menuItem != null && menuItem.isAvailable) {
        for (int i = 0; i < orderItem.quantity; i++) {
          cart.addItem(menuItem);
        }
        addedCount++;
      }
    }

    if (context.mounted) {
      if (addedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added $addedCount items to cart from ${restaurant.name}'),
            action: SnackBarAction(
              label: 'View Cart',
              onPressed: () {
                // Navigate to cart tab in home screen
                // Or push cart screen
              },
            ),
          ),
        );
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RestaurantDetailScreen(restaurant: restaurant)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Items from this order are no longer available')),
        );
      }
    }
  }
}

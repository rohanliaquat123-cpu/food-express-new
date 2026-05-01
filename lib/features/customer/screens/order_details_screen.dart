import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/app_theme.dart';
import '../../../models/order_model.dart';
import '../../../services/tracking_service.dart';
import '../../../services/restaurant_service.dart';
import 'order_tracking_screen.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/error_state.dart';

class OrderDetailsScreen extends ConsumerWidget {
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderStreamProvider(orderId));

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Order Details'),
        actions: [
          if (orderAsync.value != null &&
              orderAsync.value!.status != OrderStatus.delivered &&
              orderAsync.value!.status != OrderStatus.cancelled)
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OrderTrackingScreen(orderId: orderId),
                ),
              ),
              child: const Text(
                'Track',
                style: TextStyle(color: AppColors.crimson),
              ),
            ),
        ],
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null)
            return const Center(child: Text('Order not found'));
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildRestaurantHeader(order),
                const SizedBox(height: 24),
                _buildStatusTimeline(order),
                const SizedBox(height: 24),
                _buildItemsList(order),
                const SizedBox(height: 24),
                _buildPaymentInfo(order),
                const SizedBox(height: 24),
                _buildDeliveryInfo(order),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
        loading: () => const LoadingState(message: 'Loading order details...'),
        error: (e, s) => ErrorState(
          error: e.toString(),
          onRetry: () => ref.invalidate(orderStreamProvider(orderId)),
        ),
      ),
    );
  }

  Widget _buildRestaurantHeader(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(12),
            ),
            child: order.restaurantLogoUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      order.restaurantLogoUrl!,
                      fit: BoxFit.cover,
                    ),
                  )
                : const Icon(Icons.restaurant, color: AppColors.crimson),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.restaurantName ?? 'Restaurant',
                  style: AppTextStyles.labelBold,
                ),
                Text(
                  'Order #${order.id.length >= 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase()}',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Rs. ${order.totalAmount.toInt()}',
                style: AppTextStyles.priceTag,
              ),
              Text(
                DateFormat('MMM dd, hh:mm a').format(order.createdAt),
                style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusTimeline(OrderModel order) {
    final statuses = OrderStatus.values
        .where((s) => s != OrderStatus.cancelled)
        .toList();
    final currentIdx = statuses.indexOf(order.status);

    // If cancelled, show a different simple view
    if (order.status == OrderStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.red.shade100),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel, color: Colors.red),
            const SizedBox(width: 12),
            Text(
              'This order was cancelled',
              style: AppTextStyles.labelBold.copyWith(
                color: Colors.red.shade900,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order Status', style: AppTextStyles.labelBold),
          const SizedBox(height: 16),
          ...List.generate(statuses.length, (index) {
            final status = statuses[index];
            final isCompleted = index <= currentIdx;
            final isLast = index == statuses.length - 1;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? AppColors.crimson
                            : Colors.grey.shade200,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isCompleted
                              ? AppColors.crimson
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: isCompleted
                          ? const Icon(
                              Icons.check,
                              size: 12,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    if (!isLast)
                      Container(
                        width: 2,
                        height: 30,
                        color: index < currentIdx
                            ? AppColors.crimson
                            : Colors.grey.shade200,
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      _formatStatus(status),
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: isCompleted
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontWeight: isCompleted
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildItemsList(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order Summary', style: AppTextStyles.labelBold),
          const SizedBox(height: 16),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${item.quantity}x',
                      style: AppTextStyles.labelBold.copyWith(
                        color: AppColors.crimson,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: AppTextStyles.labelBold.copyWith(fontSize: 14),
                        ),
                        if (item.specialInstructions != null)
                          Text(
                            item.specialInstructions!,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    'Rs. ${(item.price * item.quantity).toInt()}',
                    style: AppTextStyles.labelBold,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 32),
          _priceRow(
            'Subtotal',
            'Rs. ${(order.totalAmount - 150 - (order.totalAmount * 0.05)).toInt()}',
          ), // Approx for display
          _priceRow('Delivery Fee', 'Rs. 150'),
          const SizedBox(height: 8),
          _priceRow('Total', 'Rs. ${order.totalAmount.toInt()}', isBold: true),
        ],
      ),
    );
  }

  Widget _buildPaymentInfo(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Payment Information', style: AppTextStyles.labelBold),
          const SizedBox(height: 16),
          _infoRow(Icons.payments_outlined, 'Method', order.paymentMethod),
          _infoRow(
            Icons.info_outline,
            'Status',
            order.paymentStatus.toUpperCase(),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryInfo(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Delivery Address', style: AppTextStyles.labelBold),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.location_on, color: AppColors.crimson, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  order.deliveryLocation.address!,
                  style: AppTextStyles.bodyLarge,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isBold ? AppTextStyles.labelBold : AppTextStyles.bodySmall,
          ),
          Text(
            value,
            style: isBold ? AppTextStyles.priceTag : AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Text(
            label,
            style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textMuted),
          ),
          const Spacer(),
          Text(value, style: AppTextStyles.labelBold),
        ],
      ),
    );
  }

  String _formatStatus(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'Order Placed';
      case OrderStatus.accepted:
        return 'Confirmed';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.readyForPickup:
        return 'Ready';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }
}

final orderStreamProvider = StreamProvider.family<OrderModel?, String>((
  ref,
  id,
) {
  return ref.watch(trackingServiceProvider).streamOrder(id);
});

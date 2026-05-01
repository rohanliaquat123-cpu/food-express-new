import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../models/order_model.dart';
import '../../../services/order_service.dart';
import '../../../core/app_theme.dart';

class OrderManagementScreen extends ConsumerStatefulWidget {
  final String restaurantId;

  const OrderManagementScreen({super.key, required this.restaurantId});

  @override
  ConsumerState<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends ConsumerState<OrderManagementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(restaurantOrdersProvider(widget.restaurantId));

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Order Management'),
        backgroundColor: AppColors.crimson,
        foregroundColor: AppColors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.white,
          labelColor: AppColors.white,
          unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Scheduled'),
          ],
        ),
      ),
      body: ordersAsync.when(
        data: (orders) {
          final activeOrders = orders.where((o) => !o.isScheduled && o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled).toList();
          final scheduledOrders = orders.where((o) => o.isScheduled && o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildOrderList(activeOrders, 'No active orders'),
              _buildOrderList(scheduledOrders, 'No scheduled orders'),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildOrderList(List<OrderModel> orders, String emptyMessage) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(emptyMessage, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return _OrderCard(order: order);
      },
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final OrderModel order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${order.id.length >= 5 ? order.id.substring(order.id.length - 5).toUpperCase() : order.id.toUpperCase()}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    Text(
                      DateFormat('MMM dd, hh:mm a').format(order.createdAt),
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
                _buildStatusChip(order.status),
              ],
            ),
            if (order.isScheduled && order.scheduledAt != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 16, color: Colors.amber),
                    const SizedBox(width: 8),
                    Text(
                      'Scheduled for: ${DateFormat('MMM dd, hh:mm a').format(order.scheduledAt!)}',
                      style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 32),
            ...order.items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.crimson.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${item.quantity}x',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.crimson, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w500))),
                  Text('Rs. ${(item.price * item.quantity).toStringAsFixed(0)}'),
                ],
              ),
            )),
            if (order.specialInstructions != null && order.specialInstructions!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Note: ${order.specialInstructions}',
                style: TextStyle(color: Colors.grey[700], fontSize: 13, fontStyle: FontStyle.italic),
              ),
            ],
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Amount', style: TextStyle(fontWeight: FontWeight.w500)),
                Text(
                  'Rs. ${order.totalAmount.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.crimson, fontSize: 20),
                ),
              ],
            ),
            if (order.preparationTimeMinutes != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 16, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    'Prep time: ${order.preparationTimeMinutes} mins',
                    style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            if (order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled)
              _buildActionButtons(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        if (order.status == OrderStatus.pending)
          Expanded(
            child: ElevatedButton(
              onPressed: () => _showAcceptOrderDialog(context, ref),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Accept Order', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        if (order.status == OrderStatus.accepted)
          Expanded(
            child: ElevatedButton(
              onPressed: () => _updateStatus(ref, OrderStatus.preparing),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Start Preparing', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        if (order.status == OrderStatus.preparing)
          Expanded(
            child: ElevatedButton(
              onPressed: () => _updateStatus(ref, OrderStatus.readyForPickup),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Ready for Pickup', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        if (order.status == OrderStatus.pending) ...[
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton(
              onPressed: () => _updateStatus(ref, OrderStatus.cancelled),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ],
    );
  }

  void _showAcceptOrderDialog(BuildContext context, WidgetRef ref) {
    int prepTime = 20;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Accept Order'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Estimated preparation time (minutes):'),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => setState(() => prepTime = (prepTime > 5 ? prepTime - 5 : 5)),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$prepTime', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  IconButton(
                    onPressed: () => setState(() => prepTime += 5),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                ref.read(orderServiceProvider).updateOrder(order.id, {
                  'status': OrderStatus.accepted.name,
                  'preparationTimeMinutes': prepTime,
                });
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Confirm', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _updateStatus(WidgetRef ref, OrderStatus status) {
    ref.read(orderServiceProvider).updateOrderStatus(order.id, status);
  }

  Widget _buildStatusChip(OrderStatus status) {
    Color color;
    switch (status) {
      case OrderStatus.pending: color = Colors.orange; break;
      case OrderStatus.accepted: color = Colors.green; break;
      case OrderStatus.preparing: color = Colors.blue; break;
      case OrderStatus.readyForPickup: color = Colors.purple; break;
      case OrderStatus.outForDelivery: color = Colors.indigo; break;
      case OrderStatus.delivered: color = Colors.teal; break;
      case OrderStatus.cancelled: color = Colors.red; break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/app_theme.dart';
import '../../../models/cart_item_model.dart';
import '../../../models/order_model.dart';
import '../../../models/delivery_location_model.dart';
import '../../../services/order_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/notification_service.dart';
import '../providers/cart_provider.dart';
import '../../../services/allergy_service.dart';
import '../../../models/user_model.dart';
import 'payment_method_screen.dart';
import 'checkout_screen.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  TimeOfDay? _reminderTime;

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('My Cart'),
        backgroundColor: AppColors.crimson,
        foregroundColor: AppColors.white,
        actions: [
          if (cartState.totalItems > 0)
            TextButton(
              onPressed: () => ref.read(cartProvider.notifier).clearCart(),
              child: const Text(
                'Clear',
                style: TextStyle(
                  color: AppColors.white,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
      body: cartState.isEmpty
          ? _buildEmptyCart()
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // ─── Allergy Awareness Section ───
                      _buildAllergyWarning(ref),

                      const SizedBox(height: 8),

                      // Cart items
                      ...cartState.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _CartItemTile(item: item),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Order Summary Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.crimson.withValues(alpha: 0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order Summary',
                              style: AppTextStyles.headingSmall,
                            ),
                            const SizedBox(height: 16),
                            _summaryRow(
                              'Subtotal',
                              'Rs. ${cartState.subtotal.toStringAsFixed(0)}',
                            ),
                            const SizedBox(height: 8),
                            _summaryRow('Delivery fee', 'Rs. 49'),
                            const SizedBox(height: 8),
                            _summaryRow(
                              'Tax (5%)',
                              'Rs. ${(cartState.subtotal * 0.05).toStringAsFixed(0)}',
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(),
                            ),
                            _summaryRow(
                              'Total',
                              'Rs. ${(cartState.subtotal + 49 + cartState.subtotal * 0.05).toStringAsFixed(0)}',
                              bold: true,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // ─── Scheduled Reminder ───
                      _buildReminderCard(),
                    ],
                  ),
                ),

                // Allergy Acknowledgment (if needed)
                _buildAllergyAcknowledgment(ref),

                // Checkout button
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _allergyAcknowledged,
                      builder: (context, acknowledged, _) {
                        final hasConflicts = _hasConflicts(ref);
                        final canProceed = !hasConflicts || acknowledged;

                        return GestureDetector(
                          onTap: canProceed ? _placeOrder : null,
                          child: Container(
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: canProceed
                                    ? [
                                        AppColors.crimsonDark,
                                        AppColors.crimsonLight,
                                      ]
                                    : [Colors.grey, Colors.grey[400]!],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                if (canProceed)
                                  BoxShadow(
                                    color: AppColors.crimson.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                'Place Order  •  Rs. ${(cartState.subtotal + 49 + cartState.subtotal * 0.05).toStringAsFixed(0)}',
                                style: AppTextStyles.buttonText,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  final ValueNotifier<bool> _allergyAcknowledged = ValueNotifier(false);

  bool _hasConflicts(WidgetRef ref) {
    final user = ref.read(userStreamProvider).value;
    if (user == null) return false;
    final cartState = ref.read(cartProvider);
    final cartItems = cartState.items.map((i) => i.menuItem).toList();
    return AllergyService.getAllergyConflicts(
      cartItems,
      user.allergyInfo,
    ).isNotEmpty;
  }

  Widget _buildAllergyAcknowledgment(WidgetRef ref) {
    if (!_hasConflicts(ref)) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _allergyAcknowledged,
              builder: (context, acknowledged, _) {
                return Checkbox(
                  value: acknowledged,
                  onChanged: (val) => _allergyAcknowledged.value = val ?? false,
                  activeColor: Colors.orange,
                );
              },
            ),
            const Expanded(
              child: Text(
                'I acknowledge the allergy warning and still want to proceed.',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.orange,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.alarm_rounded, color: Colors.orange),
              const SizedBox(width: 12),
              Text(
                'Meal Reminder',
                style: AppTextStyles.headingSmall.copyWith(
                  color: Colors.orange,
                ),
              ),
              const Spacer(),
              if (_reminderTime != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                  onPressed: () => setState(() => _reminderTime = null),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Schedule a reminder to eat this meal later.',
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.now(),
              );
              if (time != null) setState(() => _reminderTime = time);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _reminderTime != null
                  ? Colors.orange
                  : Colors.grey[200],
              foregroundColor: _reminderTime != null
                  ? Colors.white
                  : Colors.black87,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              _reminderTime != null
                  ? 'Reminder set for ${_reminderTime!.format(context)}'
                  : 'Pick a Time',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _placeOrder() async {
    final user = ref.read(userStreamProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to place order')),
      );
      return;
    }

    if (mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const CheckoutScreen(),
        ),
      );
    }
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: const BoxDecoration(
              color: AppColors.blush,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Opacity(
                opacity: 0.5,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Your cart is empty', style: AppTextStyles.headingMedium),
          const SizedBox(height: 8),
          Text(
            'Add items from a restaurant to get started',
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildAllergyWarning(WidgetRef ref) {
    final user = ref.watch(userStreamProvider).value;
    final cartState = ref.watch(cartProvider);

    if (user == null) return const SizedBox.shrink();

    final userAllergies = user.allergyInfo;
    final cartItems = cartState.items.map((i) => i.menuItem).toList();
    final conflicts = AllergyService.getAllergyConflicts(
      cartItems,
      userAllergies,
    );

    if (userAllergies.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.grey, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Add your allergies in profile for safety alerts.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (conflicts.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                'Allergy Alert',
                style: AppTextStyles.labelBold.copyWith(color: Colors.orange),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              style: AppTextStyles.bodySmall.copyWith(color: Colors.black87),
              children: [
                const TextSpan(text: 'This order contains items with '),
                ...conflicts.asMap().entries.map((entry) {
                  final isLast = entry.key == conflicts.length - 1;
                  return TextSpan(
                    text: "'${entry.value}'${isLast ? '' : ', '}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  );
                }),
                const TextSpan(text: ' which you are allergic to.'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: conflicts
                .map(
                  (c) => Chip(
                    label: Text(c),
                    backgroundColor: Colors.orange.withValues(alpha: 0.15),
                    side: BorderSide.none,
                    labelStyle: const TextStyle(
                      color: Colors.orange,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    final style = bold
        ? AppTextStyles.headingSmall
        : AppTextStyles.bodyLarge.copyWith(color: AppColors.textSecondary);
    final valueStyle = bold
        ? AppTextStyles.headingSmall.copyWith(color: AppColors.crimson)
        : AppTextStyles.labelBold;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: valueStyle),
      ],
    );
  }
}

class _CartItemTile extends ConsumerWidget {
  final CartItem item;
  const _CartItemTile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.crimson.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                _categoryEmoji(item.menuItem.category),
                style: const TextStyle(fontSize: 28),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.menuItem.name, style: AppTextStyles.headingSmall),
                const SizedBox(height: 4),
                Text(
                  'Rs. ${item.menuItem.price.toStringAsFixed(0)} each',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.crimson,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _qtyBtn(
                  Icons.remove,
                  () =>
                      ref.read(cartProvider.notifier).removeItem(item.menuItem),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '${item.quantity}',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
                _qtyBtn(
                  Icons.add,
                  () => ref.read(cartProvider.notifier).addItem(item.menuItem),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Rs. ${item.subtotal.toStringAsFixed(0)}',
            style: AppTextStyles.priceTag,
          ),
        ],
      ),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.white, size: 16),
      ),
    );
  }

  String _categoryEmoji(String category) {
    switch (category.toLowerCase()) {
      case 'burgers':
        return '🍔';
      case 'pizzas':
        return '🍕';
      case 'sides':
        return '🍟';
      case 'drinks':
        return '🥤';
      case 'biryani':
        return '🍛';
      case 'karahi':
        return '🥘';
      case 'bbq':
        return '🍢';
      default:
        return '🍽️';
    }
  }
}

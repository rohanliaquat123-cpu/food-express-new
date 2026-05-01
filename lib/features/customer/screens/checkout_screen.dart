import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_express/services/restaurant_service.dart';
import 'package:intl/intl.dart';
import '../../../core/app_theme.dart';
import '../../../models/order_model.dart';
import '../../../models/delivery_location_model.dart';
import '../../../models/address_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/allergy_service.dart';
import '../providers/cart_provider.dart';
import '../providers/address_provider.dart';
import 'payment_method_screen.dart';
import 'add_edit_address_screen.dart';
import 'package:uuid/uuid.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _instructionsController = TextEditingController();
  final _couponController = TextEditingController();

  AddressModel? _selectedAddress;
  bool _isScheduled = false;
  DateTime? _scheduledDate;
  TimeOfDay? _scheduledTime;

  @override
  void initState() {
    super.initState();
    // Default to first address if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final addresses = ref.read(userAddressesProvider).value;
      if (addresses != null && addresses.isNotEmpty) {
        setState(
          () => _selectedAddress = addresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => addresses.first,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _instructionsController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  double get _deliveryFee => 150.0;
  double get _taxRate => 0.05; // 5% tax

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);
    final userAsync = ref.watch(currentUserDataProvider);
    final allergyConflicts = ref.watch(allergyConflictsProvider);

    if (cartState.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: const Center(child: Text('Your cart is empty')),
      );
    }

    final subtotal = cartState.subtotal;
    final tax = subtotal * _taxRate;
    final total = subtotal + tax + _deliveryFee;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(title: const Text('Confirm Order'), elevation: 0),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ─── Allergy Warning ───
                if (allergyConflicts.isNotEmpty)
                  _buildAllergyWarning(allergyConflicts),

                // ─── Delivery Address ───
                _buildSectionHeader(
                  'Delivery Address',
                  Icons.location_on_outlined,
                ),
                ref
                    .watch(userAddressesProvider)
                    .when(
                      data: (addresses) => _buildAddressSelector(addresses),
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, __) => const Text('Error loading addresses'),
                    ),
                const SizedBox(height: 24),

                // ─── Order Summary ───
                _buildSectionHeader(
                  'Order Summary',
                  Icons.shopping_bag_outlined,
                ),
                _buildOrderItems(cartState.items),
                const SizedBox(height: 24),

                // ─── Scheduling ───
                _buildSectionHeader(
                  'Delivery Schedule',
                  Icons.access_time_outlined,
                ),
                _buildSchedulingSection(),
                const SizedBox(height: 24),

                // ─── Special Instructions ───
                _buildSectionHeader(
                  'Special Instructions',
                  Icons.note_add_outlined,
                ),
                _buildInstructionsField(),
                const SizedBox(height: 24),

                // ─── Coupon Code ───
                _buildSectionHeader('Apply Coupon', Icons.local_offer_outlined),
                _buildCouponField(),
                const SizedBox(height: 24),

                // ─── Price Breakdown ───
                _buildPriceBreakdown(subtotal, tax, _deliveryFee, total),
                const SizedBox(height: 100), // Space for bottom button
              ],
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomAction(total, allergyConflicts),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.crimson, size: 20),
          const SizedBox(width: 8),
          Text(title, style: AppTextStyles.headingSmall),
        ],
      ),
    );
  }

  Widget _buildAllergyWarning(List<String> conflicts) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.amber,
            size: 32,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Allergy Warning!',
                  style: AppTextStyles.labelBold.copyWith(
                    color: Colors.amber.shade900,
                  ),
                ),
                Text(
                  'Items in your cart contain allergens you are sensitive to: ${conflicts.join(", ")}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.amber.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressSelector(List<AddressModel> addresses) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          if (addresses.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('No addresses saved', style: AppTextStyles.bodySmall),
            )
          else
            ...addresses.map((addr) {
              final isSelected = _selectedAddress?.id == addr.id;
              return ListTile(
                onTap: () => setState(() => _selectedAddress = addr),
                leading: Icon(
                  isSelected ? Icons.check_circle : Icons.circle_outlined,
                  color: isSelected ? AppColors.crimson : AppColors.textMuted,
                ),
                title: Text(addr.label, style: AppTextStyles.labelBold),
                subtitle: Text(
                  addr.fullAddress,
                  style: AppTextStyles.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.keyboard_arrow_right, size: 18),
              );
            }),
          const Divider(height: 1),
          TextButton.icon(
            onPressed: _addNewAddress,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add New Address'),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItems(List<dynamic> items) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, indent: 16, endIndent: 16),
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            title: Text(item.menuItem.name, style: AppTextStyles.labelBold),
            subtitle: Text(
              'Qty: ${item.quantity}',
              style: AppTextStyles.bodySmall,
            ),
            trailing: Text(
              'Rs. ${item.subtotal.toInt()}',
              style: AppTextStyles.labelBold,
            ),
          );
        },
      ),
    );
  }

  Widget _buildSchedulingSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          SwitchListTile(
            title: const Text(
              'Schedule for later',
              style: AppTextStyles.labelBold,
            ),
            value: _isScheduled,
            activeColor: AppColors.crimson,
            onChanged: (val) => setState(() => _isScheduled = val),
          ),
          if (_isScheduled) ...[
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: _selectDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(
                      _scheduledDate == null
                          ? 'Select Date'
                          : DateFormat('MMM dd, yyyy').format(_scheduledDate!),
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: _selectTime,
                    icon: const Icon(Icons.access_time, size: 18),
                    label: Text(
                      _scheduledTime == null
                          ? 'Select Time'
                          : _scheduledTime!.format(context),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInstructionsField() {
    return TextField(
      controller: _instructionsController,
      maxLines: 2,
      decoration: const InputDecoration(
        hintText: 'e.g. Don\'t ring the bell, keep it at the gate...',
        fillColor: AppColors.white,
      ),
    );
  }

  Widget _buildCouponField() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _couponController,
            decoration: const InputDecoration(
              hintText: 'Enter Coupon Code',
              fillColor: AppColors.white,
            ),
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          child: const Text('Apply'),
        ),
      ],
    );
  }

  Widget _buildPriceBreakdown(
    double subtotal,
    double tax,
    double delivery,
    double total,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _priceRow('Subtotal', 'Rs. ${subtotal.toInt()}'),
          const SizedBox(height: 8),
          _priceRow('Delivery Fee', 'Rs. ${delivery.toInt()}'),
          const SizedBox(height: 8),
          _priceRow('Taxes (5%)', 'Rs. ${tax.toInt()}'),
          const Divider(height: 24),
          _priceRow('Total Amount', 'Rs. ${total.toInt()}', isBold: true),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool isBold = false}) {
    return Row(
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
    );
  }

  Widget _buildBottomAction(double total, List<String> allergyConflicts) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: () => _proceedToPayment(total, allergyConflicts),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Proceed to Payment'),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(hours: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 7)),
    );
    if (picked != null) setState(() => _scheduledDate = picked);
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => _scheduledTime = picked);
  }

  void _addNewAddress() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddEditAddressScreen()),
    );
  }

  void _proceedToPayment(double total, List<String> allergyConflicts) async {
    if (_selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a delivery address')),
      );
      return;
    }

    if (_isScheduled && (_scheduledDate == null || _scheduledTime == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both date and time for scheduling'),
        ),
      );
      return;
    }

    final cartState = ref.read(cartProvider);
    final user = ref.read(currentUserDataProvider).value;

    DateTime? scheduledAt;
    if (_isScheduled && _scheduledDate != null && _scheduledTime != null) {
      scheduledAt = DateTime(
        _scheduledDate!.year,
        _scheduledDate!.month,
        _scheduledDate!.day,
        _scheduledTime!.hour,
        _scheduledTime!.minute,
      );
    }

    // Fetch restaurant details for order history
    String? restaurantName;
    String? restaurantLogoUrl;
    if (cartState.restaurantId != null) {
      final restaurant = await ref
          .read(restaurantServiceProvider)
          .getRestaurant(cartState.restaurantId!);
      restaurantName = restaurant?.name;
      restaurantLogoUrl = restaurant?.logoUrl;
    }

    final order = OrderModel(
      id: const Uuid().v4(),
      customerId: user?.id ?? 'guest',
      restaurantId: cartState.restaurantId ?? '',
      items: cartState.items
          .map(
            (i) => OrderItem(
              menuItemId: i.menuItem.id,
              name: i.menuItem.name,
              quantity: i.quantity,
              price: i.menuItem.price,
            ),
          )
          .toList(),
      totalAmount: total,
      deliveryLocation: _selectedAddress!.toDeliveryLocation(),
      status: OrderStatus.pending,
      isScheduled: _isScheduled,
      scheduledAt: scheduledAt,
      specialInstructions: _instructionsController.text,
      hasAllergyWarning: allergyConflicts.isNotEmpty,
      conflictingAllergens: allergyConflicts,
      createdAt: DateTime.now(),
      paymentMethod: 'COD', // Default
      paymentStatus: 'pending', // Default
      restaurantName: restaurantName,
      restaurantLogoUrl: restaurantLogoUrl,
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PaymentMethodScreen(order: order)),
    );
  }
}

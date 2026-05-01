import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/app_theme.dart';
import '../../../models/order_model.dart';
import '../../../services/order_service.dart';
import '../../../services/notification_service.dart';
import '../providers/cart_provider.dart';
import 'order_success_screen.dart';

class PaymentMethodScreen extends ConsumerStatefulWidget {
  final OrderModel order;

  const PaymentMethodScreen({super.key, required this.order});

  @override
  ConsumerState<PaymentMethodScreen> createState() =>
      _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends ConsumerState<PaymentMethodScreen> {
  String _selectedMethod = 'COD';
  String? _selectedBank;
  bool _isProcessing = false;

  final List<String> _banks = [
    'EasyPaisa',
    'JazzCash',
    'HBL',
    'Alfalah',
    'UBL',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(title: const Text('Payment Method'), elevation: 0),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildSectionTitle('Select Payment Method'),
                const SizedBox(height: 16),

                // ─── COD ───
                _buildPaymentOption(
                  id: 'COD',
                  title: 'Cash on Delivery',
                  subtitle: 'Pay when you receive your food',
                  icon: Icons.money_rounded,
                  color: Colors.green,
                ),
                const SizedBox(height: 12),

                // ─── Online Payment ───
                _buildPaymentOption(
                  id: 'ONLINE',
                  title: 'Online Payment',
                  subtitle: 'Pay via Bank, EasyPaisa or JazzCash',
                  icon: Icons.account_balance_rounded,
                  color: Colors.blue,
                ),

                if (_selectedMethod == 'ONLINE') ...[
                  const SizedBox(height: 16),
                  _buildBankSelector(),
                ],

                const SizedBox(height: 12),

                // // ─── Wallet (Coming Soon) ───
                // _buildPaymentOption(
                //   id: 'WALLET',
                //   title: 'Food Express Wallet',
                //   subtitle: 'Coming Soon',
                //   icon: Icons.account_balance_wallet_rounded,
                //   color: Colors.purple,
                //   isDisabled: true,
                // ),
                const SizedBox(height: 32),
                _buildSectionTitle('Order Summary'),
                const SizedBox(height: 16),
                _buildSummaryCard(),
              ],
            ),
          ),
          _buildBottomAction(),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.headingSmall.copyWith(fontSize: 16),
    );
  }

  Widget _buildBankSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Bank / Wallet',
          style: AppTextStyles.labelBold.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _banks.map((bank) {
            final isSelected = _selectedBank == bank;
            return ChoiceChip(
              label: Text(bank),
              selected: isSelected,
              onSelected: (selected) {
                setState(() => _selectedBank = selected ? bank : null);
              },
              selectedColor: AppColors.crimson,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppColors.textPrimary,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              backgroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.crimson
                      : Colors.grey.withOpacity(0.2),
                ),
              ),
              showCheckmark: false,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPaymentOption({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    bool isDisabled = false,
  }) {
    final isSelected = _selectedMethod == id;
    return GestureDetector(
      onTap: isDisabled ? null : () => setState(() => _selectedMethod = id),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDisabled ? Colors.grey.withOpacity(0.05) : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.crimson
                : Colors.grey.withOpacity(0.1),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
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
                color: isDisabled
                    ? Colors.grey.withOpacity(0.1)
                    : color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isDisabled ? Colors.grey : color,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.labelBold.copyWith(
                      fontSize: 15,
                      color: isDisabled ? Colors.grey : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12,
                      color: isDisabled ? Colors.grey : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (isDisabled)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Soon',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              Radio<String>(
                value: id,
                groupValue: _selectedMethod,
                activeColor: AppColors.crimson,
                onChanged: (val) {
                  if (val != null) setState(() => _selectedMethod = val);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _summaryRow(
            'Item Subtotal',
            'Rs. ${(widget.order.totalAmount - 150 - (widget.order.totalAmount * 0.05)).toInt()}',
          ),
          const SizedBox(height: 8),
          _summaryRow('Delivery Fee', 'Rs. 150'),
          const SizedBox(height: 8),
          _summaryRow(
            'Taxes (5%)',
            'Rs. ${(widget.order.totalAmount * 0.05).toInt()}',
          ),
          const Divider(height: 24),
          _summaryRow(
            'Total Payable',
            'Rs. ${widget.order.totalAmount.toInt()}',
            bold: true,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: bold ? AppTextStyles.labelBold : AppTextStyles.bodySmall,
        ),
        Text(
          value,
          style: bold ? AppTextStyles.priceTag : AppTextStyles.bodySmall,
        ),
      ],
    );
  }

  Widget _buildBottomAction() {
    bool canProceed = true;
    if (_selectedMethod == 'ONLINE' && _selectedBank == null) {
      canProceed = false;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: (_isProcessing || !canProceed) ? null : _handlePayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: AppColors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    _selectedMethod == 'COD'
                        ? 'Place Order'
                        : 'Pay via $_selectedBank',
                    style: AppTextStyles.buttonText,
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _handlePayment() async {
    setState(() => _isProcessing = true);

    try {
      if (_selectedMethod == 'ONLINE') {
        // Simulate Bank Gateway Delay
        await Future.delayed(const Duration(seconds: 2));
      }

      final finalizedOrder = widget.order.copyWith(
        paymentMethod: _selectedMethod == 'ONLINE'
            ? 'Online ($_selectedBank)'
            : _selectedMethod,
        paymentStatus: _selectedMethod == 'COD' ? 'pending' : 'paid',
      );

      // Save to Firestore
      await ref.read(orderServiceProvider).placeOrder(finalizedOrder);

      // Send Success Notification
      await ref
          .read(notificationServiceProvider)
          .sendOrderUpdateNotification(
            finalizedOrder.customerId,
            finalizedOrder.id,
            'placed successfully via ${finalizedOrder.paymentMethod}',
          );

      // Clear Cart
      ref.read(cartProvider.notifier).clearCart();

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => OrderSuccessScreen(orderId: finalizedOrder.id),
          ),
          (route) => route.isFirst,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment Failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:food_express/core/app_theme.dart';
import 'package:food_express/services/ai_service.dart';
import 'package:food_express/services/restaurant_service.dart';

import 'package:food_express/models/menu_item_model.dart';
import 'package:food_express/models/order_model.dart';

import 'package:food_express/services/order_service.dart';
import 'package:food_express/services/auth_service.dart';
import 'package:food_express/models/delivery_location_model.dart';

class VoiceOrderingScreen extends ConsumerStatefulWidget {
  const VoiceOrderingScreen({super.key});

  @override
  ConsumerState<VoiceOrderingScreen> createState() =>
      _VoiceOrderingScreenState();
}

class _VoiceOrderingScreenState extends ConsumerState<VoiceOrderingScreen>
    with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  late AnimationController _waveController;

  bool _isListening = false;
  String _text = 'Press the button and start speaking...';
  ParsedOrder? _parsedOrder;
  bool _isParsing = false;

  final _restaurantController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _timeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveController.dispose();
    _restaurantController.dispose();
    _instructionsController.dispose();
    _allergiesController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            if (mounted && _isListening) setState(() => _isListening = false);
          }
        },
        onError: (val) {
          if (mounted) {
            setState(() => _isListening = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Speech Recognition Error: ${val.errorMsg}'),
              ),
            );
          }
        },
      );
      if (available) {
        setState(() {
          _isListening = true;
          _text = 'Listening...';
          _parsedOrder = null;
        });
        _speech.listen(
          onResult: (val) => setState(() {
            _text = val.recognizedWords;
          }),
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 5),
          partialResults: true,
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
      _parseVoiceInput();
    }
  }

  Future<void> _parseVoiceInput() async {
    if (_text.isEmpty ||
        _text == 'Press the button and start speaking...' ||
        _text == 'Listening...')
      return;

    setState(() {
      _isParsing = true;
    });

    try {
      final restaurants = ref.read(restaurantsStreamProvider).value ?? [];
      final restaurantNames = restaurants.map((r) => r.name).toList();

      final result = await ref
          .read(aiServiceProvider)
          .parseOrder(_text, restaurantNames);

      if (result != null) {
        _restaurantController.text = result.restaurantName ?? '';
        _instructionsController.text = result.specialInstructions ?? '';
        _allergiesController.text = result.allergies ?? '';
        _timeController.text = result.deliveryTime ?? '';

        // Match items
        if (result.restaurantName != null) {
          await _matchItemsAndCalculateTotal(
            result.restaurantName!,
            result.items,
          );
        } else {
          // If no restaurant found, we can't match menu items yet
          _matchedOrderItems = result.items
              .map(
                (pi) => OrderItem(
                  menuItemId: 'unknown',
                  name: pi.itemName,
                  quantity: pi.quantity,
                  price: 0,
                  specialInstructions: pi.specialInstructions,
                ),
              )
              .toList();
          _totalAmount = 0;
        }
      }

      setState(() {
        _parsedOrder = result;
        _isParsing = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error parsing input: $e')));
        setState(() => _isParsing = false);
      }
    }
  }

  double _totalAmount = 0;
  List<OrderItem> _matchedOrderItems = [];

  Future<void> _matchItemsAndCalculateTotal(
    String restaurantName,
    List<ParsedOrderItem> parsedItems,
  ) async {
    final restaurants = ref.read(restaurantsStreamProvider).value ?? [];

    // Find best match for restaurant
    final matchedRestaurant = restaurants.firstWhere(
      (r) =>
          r.name.toLowerCase().contains(restaurantName.toLowerCase()) ||
          restaurantName.toLowerCase().contains(r.name.toLowerCase()),
      orElse: () => restaurants.isNotEmpty
          ? restaurants.first
          : throw 'No restaurants available',
    );

    // Fetch menu
    final menuSnapshot = await FirebaseFirestore.instance
        .collection('menu_items')
        .where('restaurantId', isEqualTo: matchedRestaurant.id)
        .get();

    final actualMenuItems = menuSnapshot.docs
        .map((doc) => MenuItem.fromMap(doc.data(), doc.id))
        .toList();

    double total = 0;
    final List<OrderItem> matchedItems = [];

    for (var parsedItem in parsedItems) {
      // Find best match by name
      final MenuItem? match = actualMenuItems
          .where(
            (m) =>
                m.name.toLowerCase().contains(
                  parsedItem.itemName.toLowerCase(),
                ) ||
                parsedItem.itemName.toLowerCase().contains(
                  m.name.toLowerCase(),
                ),
          )
          .firstOrNull;

      if (match != null) {
        matchedItems.add(
          OrderItem(
            menuItemId: match.id,
            name: match.name,
            quantity: parsedItem.quantity,
            price: match.price,
            specialInstructions: parsedItem.specialInstructions,
          ),
        );
        total += (match.price * parsedItem.quantity);
      } else {
        matchedItems.add(
          OrderItem(
            menuItemId: 'unknown',
            name: parsedItem.itemName,
            quantity: parsedItem.quantity,
            price: 0,
            specialInstructions: parsedItem.specialInstructions,
          ),
        );
      }
    }

    setState(() {
      _matchedOrderItems = matchedItems;
      _totalAmount = total;
      _restaurantController.text = matchedRestaurant.name;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Voice Ordering'),
        actions: [
          if (_parsedOrder != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => setState(() => _parsedOrder = null),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              _buildVoiceVisualizer(),
              const SizedBox(height: 24),
              _buildTranscriptCard(),
              const SizedBox(height: 24),
              if (_isParsing)
                _buildParsingIndicator()
              else if (_parsedOrder != null)
                _buildOrderReview()
              else
                _buildInstructions(),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _isParsing ? null : _buildMicButton(),
    );
  }

  Widget _buildVoiceVisualizer() {
    return Container(
      height: 140,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.crimson.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_isListening)
            AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(15, (i) {
                    final height =
                        20 + (_waveController.value * (i % 2 == 0 ? 60 : 40));
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: 4,
                      height: height,
                      decoration: BoxDecoration(
                        color: AppColors.crimson.withOpacity(0.3 + (i / 30)),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }),
                );
              },
            )
          else
            const Icon(Icons.mic_none, size: 64, color: AppColors.crimson),

          if (_isListening)
            Positioned(
              bottom: 20,
              child: Text(
                'Speak now...',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.crimson,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTranscriptCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.crimson.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.translate,
                  size: 16,
                  color: AppColors.crimson,
                ),
              ),
              const SizedBox(width: 10),
              Text('Live Transcript', style: AppTextStyles.labelBold),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _text,
            style: AppTextStyles.bodyLarge.copyWith(
              color: _text.contains('...')
                  ? AppColors.textMuted
                  : AppColors.textPrimary,
              height: 1.6,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructions() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.blush.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Try saying:',
            style: AppTextStyles.labelBold.copyWith(color: AppColors.crimson),
          ),
          const SizedBox(height: 12),
          _instructionItem('Order 2 beef burgers and a coke from Burger Hub'),
          _instructionItem('Get me a large pizza from Pizza Hut, no onions'),
          _instructionItem('I want 3 chicken wings from XYZ for 9 PM delivery'),
          _instructionItem('Allergic to nuts, get me a salad from Green Bites'),
        ],
      ),
    );
  }

  Widget _instructionItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.arrow_right, color: AppColors.crimson, size: 20),
          Expanded(child: Text(text, style: AppTextStyles.bodySmall)),
        ],
      ),
    );
  }

  Widget _buildParsingIndicator() {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const CircularProgressIndicator(
            color: AppColors.crimson,
            strokeWidth: 3,
          ),
          const SizedBox(height: 20),
          Text(
            'AI is processing your order...',
            style: AppTextStyles.headingSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Extracting items and preferences',
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildOrderReview() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Order Summary', style: AppTextStyles.headingMedium),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'AI Verified',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              _buildRestaurantPicker(),
              const SizedBox(height: 20),
              Text('Items', style: AppTextStyles.labelBold),
              const SizedBox(height: 12),
              ..._matchedOrderItems.map((item) => _buildReviewItem(item)),

              if (_totalAmount > 0) ...[
                const Divider(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total', style: AppTextStyles.headingSmall),
                    Text(
                      'Rs. ${_totalAmount.toStringAsFixed(0)}',
                      style: AppTextStyles.priceTag.copyWith(fontSize: 20),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 24),
              _buildEditableField(
                'Delivery Time',
                _timeController,
                Icons.schedule,
              ),
              const SizedBox(height: 16),
              _buildEditableField(
                'Special Instructions',
                _instructionsController,
                Icons.edit_note,
              ),
              const SizedBox(height: 16),
              _buildEditableField(
                'Allergies',
                _allergiesController,
                Icons.warning_amber,
                color: Colors.red,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 60,
          child: ElevatedButton(
            onPressed: _placeOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 4,
            ),
            child: const Text(
              'Confirm and Place Order',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => setState(() => _parsedOrder = null),
          child: Text(
            'Cancel & Clear',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildReviewItem(OrderItem item) {
    final bool isFound = item.price > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isFound
                  ? Colors.green.withOpacity(0.1)
                  : Colors.orange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isFound ? Icons.check : Icons.help_outline,
              size: 14,
              color: isFound ? Colors.green : Colors.orange,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.quantity}x ${item.name}',
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (item.specialInstructions != null)
                  Text(
                    'Note: ${item.specialInstructions}',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
          if (isFound)
            Text(
              'Rs. ${(item.price * item.quantity).toStringAsFixed(0)}',
              style: AppTextStyles.labelBold,
            )
          else
            Text(
              'N/A',
              style: AppTextStyles.bodySmall.copyWith(color: Colors.orange),
            ),
        ],
      ),
    );
  }

  Widget _buildEditableField(
    String label,
    TextEditingController controller,
    IconData icon, {
    Color? color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: TextStyle(color: color, fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Icon(
              icon,
              size: 18,
              color: AppColors.crimson.withOpacity(0.6),
            ),
            hintText: 'Add ${label.toLowerCase()}',
            isDense: true,
            fillColor: AppColors.offWhite,
          ),
        ),
      ],
    );
  }

  Widget _buildRestaurantPicker() {
    final restaurants = ref.read(restaurantsStreamProvider).value ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Restaurant',
          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.offWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value:
                  restaurants.any((r) => r.name == _restaurantController.text)
                  ? _restaurantController.text
                  : null,
              hint: const Text('Select Restaurant'),
              items: restaurants.map((r) {
                return DropdownMenuItem(
                  value: r.name,
                  child: Text(r.name, style: AppTextStyles.bodyLarge),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _restaurantController.text = val;
                  });
                  _matchItemsAndCalculateTotal(val, _parsedOrder?.items ?? []);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMicButton() {
    return GestureDetector(
      onLongPress: _listen,
      onLongPressEnd: (_) => _listen(), // Toggle off
      child: FloatingActionButton.large(
        onPressed: _listen,
        backgroundColor: _isListening ? Colors.red : AppColors.crimson,
        elevation: 8,
        child: Icon(
          _isListening ? Icons.stop : Icons.mic,
          size: 36,
          color: Colors.white,
        ),
      ),
    );
  }

  Future<void> _placeOrder() async {
    if (_matchedOrderItems.isEmpty) return;

    setState(() => _isParsing = true);

    try {
      final user = ref.read(currentUserDataProvider).value;
      if (user == null) throw 'Please log in to place an order';

      final restaurants = ref.read(restaurantsStreamProvider).value ?? [];
      final restaurantName = _restaurantController.text;

      final matchedRestaurant = restaurants.firstWhere(
        (r) => r.name.toLowerCase() == restaurantName.toLowerCase(),
        orElse: () => throw 'Please select a valid restaurant',
      );

      final order = OrderModel(
        id: 'voice_${DateTime.now().millisecondsSinceEpoch}',
        customerId: user.id,
        restaurantId: matchedRestaurant.id,
        items: _matchedOrderItems,
        totalAmount: _totalAmount + (matchedRestaurant.deliveryFee),
        deliveryLocation: user.addresses.isNotEmpty
            ? (user.addresses.firstWhere((a) => a.isDefault, orElse: () => user.addresses.first)).toDeliveryLocation()
            : throw 'Please add a delivery address in your profile first',
        status: OrderStatus.pending,
        isScheduled: _timeController.text.isNotEmpty,
        scheduledAt: _timeController.text.isNotEmpty
            ? DateTime.now().add(const Duration(hours: 1))
            : null,
        specialInstructions: _instructionsController.text,
        allergies: _allergiesController.text,
        createdAt: DateTime.now(),
        paymentMethod: 'COD',
        paymentStatus: 'pending',
      );

      await ref.read(orderServiceProvider).placeOrder(order);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order placed successfully! 🎉'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isParsing = false);
    }
  }
}

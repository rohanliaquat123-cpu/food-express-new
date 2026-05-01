import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/app_theme.dart';
import '../../../models/menu_item_model.dart';
import '../../../models/restaurant_model.dart';
import '../../../services/restaurant_service.dart';
import '../../../services/auth_service.dart';
import '../providers/cart_provider.dart';
import 'cart_screen.dart';

class RestaurantDetailScreen extends ConsumerStatefulWidget {
  final Restaurant restaurant;
  final String? scrollToItemId;

  const RestaurantDetailScreen({
    super.key,
    required this.restaurant,
    this.scrollToItemId,
  });

  @override
  ConsumerState<RestaurantDetailScreen> createState() =>
      _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState
    extends ConsumerState<RestaurantDetailScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  List<String> _categories = [];

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final menuAsync =
        ref.watch(menuItemsProvider(widget.restaurant.id));
    final cartState = ref.watch(cartProvider);

    return menuAsync.when(
      data: (items) {
        // Build category list from menu
        final cats = items.map((i) => i.category).toSet().toList()..sort();
        if (_tabController == null || cats.length != _categories.length) {
          _categories = cats;

          // Dispose old controller if it exists
          _tabController?.dispose();

          // Find index of category containing the item to scroll to
          int initialIndex = 0;
          if (widget.scrollToItemId != null) {
            final targetItem = items.firstWhere(
              (i) => i.id == widget.scrollToItemId,
              orElse: () => items.first,
            );
            initialIndex = _categories.indexOf(targetItem.category);
            if (initialIndex == -1) initialIndex = 0;
          }

          _tabController = TabController(
            length: _categories.length,
            vsync: this,
            initialIndex: initialIndex,
          );
        }
        return _buildScaffold(items, cartState);
      },
      loading: () => Scaffold(
        backgroundColor: AppColors.scaffold,
        appBar: AppBar(
          backgroundColor: AppColors.crimson,
          foregroundColor: AppColors.white,
        ),
        body: const Center(
            child: CircularProgressIndicator(color: AppColors.crimson)),
      ),
      error: (e, s) => Scaffold(
        body: Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildScaffold(List<MenuItem> allItems, CartState cartState) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            // ─── Sliver App Bar ───
            SliverAppBar(
              expandedHeight: 220,
              pinned: true,
              backgroundColor: AppColors.crimson,
              foregroundColor: AppColors.white,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.crimsonDark,
                            AppColors.crimson,
                          ],
                        ),
                      ),
                    ),
                    Center(
                      child: Text(
                        _cuisineEmoji(widget.restaurant.cuisineType),
                        style: const TextStyle(fontSize: 100),
                      ),
                    ),
                    // Gradient overlay bottom
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 80,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              AppColors.crimsonDark.withValues(alpha: 0.8),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(0),
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  height: 20,
                ),
              ),
            ),

            // ─── Restaurant Info ───
            SliverToBoxAdapter(
              child: Container(
                color: AppColors.white,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            widget.restaurant.name,
                            style: AppTextStyles.headingLarge,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.crimson,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.star,
                                  color: AppColors.star, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                widget.restaurant.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    fontFamily: 'Poppins'),
                              ),
                              Text(
                                ' (${widget.restaurant.reviewCount})',
                                style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 11,
                                    fontFamily: 'Poppins'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.restaurant.description,
                      style: AppTextStyles.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _infoBadge(Icons.access_time,
                            '${widget.restaurant.deliveryTimeMinutes} min'),
                        const SizedBox(width: 10),
                        _infoBadge(
                          Icons.delivery_dining,
                          widget.restaurant.deliveryFee == 0
                              ? 'Free delivery'
                              : 'Rs. ${widget.restaurant.deliveryFee.toStringAsFixed(0)} delivery',
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: widget.restaurant.isOpen
                                ? AppColors.success.withValues(alpha: 0.12)
                                : Colors.grey.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            widget.restaurant.isOpen ? '● Open' : '● Closed',
                            style: TextStyle(
                              color: widget.restaurant.isOpen
                                  ? AppColors.success
                                  : Colors.grey,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                  ],
                ),
              ),
            ),

            // ─── Category Tabs ───
            if (_categories.isNotEmpty)
              SliverPersistentHeader(
                pinned: true,
                delegate: _StickyTabBarDelegate(
                  TabBar(
                    controller: _tabController!,
                    isScrollable: true,
                    labelColor: AppColors.crimson,
                    unselectedLabelColor: AppColors.textMuted,
                    indicatorColor: AppColors.crimson,
                    indicatorWeight: 3,
                    tabAlignment: TabAlignment.start,
                    labelStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w400,
                      fontSize: 14,
                    ),
                    tabs: _categories.map((c) => Tab(text: c)).toList(),
                  ),
                ),
              ),
          ];
        },
        body: _categories.isEmpty
            ? _emptyMenu()
            : TabBarView(
                controller: _tabController!,
                children: _categories.map((cat) {
                  final catItems =
                      allItems.where((i) => i.category == cat).toList();
                  return _MenuCategoryList(
                    items: catItems,
                    restaurantIsOpen: widget.restaurant.isOpen,
                  );
                }).toList(),
              ),
      ),

      // ─── Cart FAB ───
      floatingActionButton: cartState.restaurantId == widget.restaurant.id &&
              cartState.totalItems > 0
          ? _CartFab(cartState: cartState)
          : null,
      floatingActionButtonLocation:
          FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _infoBadge(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }

  Widget _emptyMenu() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🍽️', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text('Menu not available yet', style: AppTextStyles.bodyLarge),
        ],
      ),
    );
  }

  String _cuisineEmoji(String cuisine) {
    switch (cuisine.toLowerCase()) {
      case 'burgers': return '🍔';
      case 'pizza': return '🍕';
      case 'pakistani': return '🍛';
      case 'chinese': return '🥡';
      default: return '🍽️';
    }
  }
}

// ─── Menu Category List ───────────────────────────────────────────

class _MenuCategoryList extends StatelessWidget {
  final List<MenuItem> items;
  final bool restaurantIsOpen;
  const _MenuCategoryList(
      {required this.items, required this.restaurantIsOpen});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
      itemCount: items.length,
      itemBuilder: (context, i) => _MenuItemCard(
        item: items[i],
        restaurantIsOpen: restaurantIsOpen,
      ),
    );
  }
}

// ─── Menu Item Card ───────────────────────────────────────────────

class _MenuItemCard extends ConsumerWidget {
  final MenuItem item;
  final bool restaurantIsOpen;
  const _MenuItemCard({required this.item, required this.restaurantIsOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final quantity = cart.quantityOf(item.id);

    return GestureDetector(
      onTap: () => _showItemDetail(context, ref),
      child: Container(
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
            // Food image / emoji
            Stack(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.blush,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      _categoryEmoji(item.category),
                      style: const TextStyle(fontSize: 42),
                    ),
                  ),
                ),
                if (item.isBestSeller)
                  Positioned(
                    top: 0,
                    left: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.crimson,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(14),
                          bottomRight: Radius.circular(8),
                        ),
                      ),
                      child: const Text('🔥',
                          style: TextStyle(fontSize: 10)),
                    ),
                  ),
              ],
            ),

            const SizedBox(width: 14),

            // Item info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: AppTextStyles.headingSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (item.isVeg)
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.success),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: AppTextStyles.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Allergens
                  if (item.allergens.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      children: item.allergens
                          .map((a) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '⚠ $a',
                                  style: const TextStyle(
                                      fontSize: 9,
                                      color: Colors.orange,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w500),
                                ),
                              ))
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Text(
                        'Rs. ${item.price.toStringAsFixed(0)}',
                        style: AppTextStyles.priceTag,
                      ),
                      const Spacer(),
                      // Quantity controls
                      if (!item.isAvailable || !restaurantIsOpen)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            restaurantIsOpen ? 'Unavailable' : 'Closed',
                            style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                                fontFamily: 'Poppins'),
                          ),
                        )
                      else if (quantity == 0)
                        GestureDetector(
                          onTap: () => _checkAllergiesAndAdd(context, ref),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 7),
                            decoration: BoxDecoration(
                              color: AppColors.crimson,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              '+ Add',
                              style: TextStyle(
                                color: AppColors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.crimson,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _qtyButton(
                                Icons.remove,
                                () => ref
                                    .read(cartProvider.notifier)
                                    .removeItem(item),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12),
                                child: Text(
                                  '$quantity',
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                              _qtyButton(
                                Icons.add,
                                () => ref
                                    .read(cartProvider.notifier)
                                    .addItem(item),
                              ),
                            ],
                          ),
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

  void _checkAllergiesAndAdd(BuildContext context, WidgetRef ref) async {
    final user = ref.read(userStreamProvider).value;
    if (user != null && item.allergens.isNotEmpty) {
      final userAllergies = user.allergyInfo.map((e) => e.toLowerCase()).toSet();
      final itemAllergens = item.allergens.map((e) => e.toLowerCase()).toSet();
      
      final intersections = userAllergies.intersection(itemAllergens);
      if (intersections.isNotEmpty) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Allergy Warning ⚠', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
            content: Text('This item contains ${intersections.join(", ")}, which matches your saved allergies. Are you sure you want to add it?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: const Text('Add Anyway'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }
    }
    ref.read(cartProvider.notifier).addItem(item);
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.white, size: 18),
      ),
    );
  }

  void _showItemDetail(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ItemDetailSheet(item: item, ref: ref),
    );
  }

  String _categoryEmoji(String category) {
    switch (category.toLowerCase()) {
      case 'burgers': return '🍔';
      case 'pizzas': return '🍕';
      case 'sides': return '🍟';
      case 'drinks': return '🥤';
      case 'biryani': return '🍛';
      case 'karahi': return '🥘';
      case 'bbq': return '🍢';
      case 'desserts': return '🍰';
      default: return '🍽️';
    }
  }
}

// ─── Item Detail Bottom Sheet ─────────────────────────────────────

class _ItemDetailSheet extends ConsumerWidget {
  final MenuItem item;
  final WidgetRef ref;
  const _ItemDetailSheet({required this.item, required this.ref});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final cart = widgetRef.watch(cartProvider);
    final quantity = cart.quantityOf(item.id);

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Food emoji big
            Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    _categoryEmoji(item.category),
                    style: const TextStyle(fontSize: 64),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(item.name,
                      style: AppTextStyles.headingLarge),
                ),
                Text('Rs. ${item.price.toStringAsFixed(0)}',
                    style: AppTextStyles.priceTag
                        .copyWith(fontSize: 18)),
              ],
            ),
            const SizedBox(height: 8),

            if (item.isBestSeller)
              Row(
                children: [
                  const Icon(Icons.local_fire_department,
                      color: AppColors.crimson, size: 16),
                  const SizedBox(width: 4),
                  Text('Best Seller',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.crimson)),
                ],
              ),
            const SizedBox(height: 12),

            Text(item.description, style: AppTextStyles.bodyLarge),
            const SizedBox(height: 20),

            // Ingredients
            if (item.ingredients.isNotEmpty) ...[
              Text('Ingredients', style: AppTextStyles.headingSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: item.ingredients
                    .map((ing) => Chip(
                          label: Text(ing),
                          backgroundColor: AppColors.blush,
                          side: BorderSide.none,
                          labelStyle: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 0),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
            ],

            // Allergens
            if (item.allergens.isNotEmpty) ...[
              Text('Allergens', style: AppTextStyles.headingSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: item.allergens
                    .map((a) => Chip(
                          label: Text('⚠ $a'),
                          backgroundColor: Colors.orange.withValues(alpha: 0.1),
                          side:
                              const BorderSide(color: Colors.orange, width: 0.5),
                          labelStyle: const TextStyle(
                              color: Colors.orange,
                              fontSize: 12,
                              fontFamily: 'Poppins'),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 0),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
              const SizedBox(height: 24),
            ],

            // Add/Remove controls
            Row(
              children: [
                if (quantity > 0) ...[
                  GestureDetector(
                    onTap: () => widgetRef
                        .read(cartProvider.notifier)
                        .removeItem(item),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.crimson, width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.remove,
                          color: AppColors.crimson),
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20),
                    child: Text('$quantity',
                        style: AppTextStyles.headingMedium),
                  ),
                ],
                Expanded(
                  child: GestureDetector(
                    onTap: () => _checkAllergiesAndAdd(context, widgetRef),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.crimsonDark, AppColors.crimsonLight],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.crimson.withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          quantity == 0
                              ? '+ Add to Cart  •  Rs. ${item.price.toStringAsFixed(0)}'
                              : 'Add More  •  Rs. ${item.price.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _checkAllergiesAndAdd(BuildContext context, WidgetRef ref) async {
    final user = ref.read(userStreamProvider).value;
    if (user != null && item.allergens.isNotEmpty) {
      final userAllergies = user.allergyInfo.map((e) => e.toLowerCase()).toSet();
      final itemAllergens = item.allergens.map((e) => e.toLowerCase()).toSet();
      
      final intersections = userAllergies.intersection(itemAllergens);
      if (intersections.isNotEmpty) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Allergy Warning ⚠', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
            content: Text('This item contains ${intersections.join(", ")}, which matches your saved allergies. Are you sure you want to add it?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: const Text('Add Anyway'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }
    }
    ref.read(cartProvider.notifier).addItem(item);
  }

  String _categoryEmoji(String category) {
    switch (category.toLowerCase()) {
      case 'burgers': return '🍔';
      case 'pizzas': return '🍕';
      case 'sides': return '🍟';
      case 'drinks': return '🥤';
      case 'biryani': return '🍛';
      case 'karahi': return '🥘';
      case 'bbq': return '🍢';
      case 'desserts': return '🍰';
      default: return '🍽️';
    }
  }
}

// ─── Cart FAB ─────────────────────────────────────────────────────

class _CartFab extends StatelessWidget {
  final CartState cartState;
  const _CartFab({required this.cartState});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CartScreen()),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.crimsonDark, AppColors.crimsonLight],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.crimson.withValues(alpha: 0.4),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  '${cartState.totalItems}',
                  style: const TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      fontFamily: 'Poppins'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('View Cart',
                  style: AppTextStyles.buttonText),
            ),
            Builder(builder: (context) {
              return Text(
                'Rs. ${cartState.subtotal.toStringAsFixed(0)}',
                style: AppTextStyles.buttonText,
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ─── Sticky Tab Bar Delegate ──────────────────────────────────────

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _StickyTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.white,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _StickyTabBarDelegate oldDelegate) => false;
}

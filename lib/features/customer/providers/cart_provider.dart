import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_express/models/cart_item_model.dart';
import 'package:food_express/models/menu_item_model.dart';

// ─── Cart State ───────────────────────────────────────────────────

class CartState {
  final List<CartItem> items;
  final String? restaurantId; // Enforce one restaurant per cart

  const CartState({this.items = const [], this.restaurantId});

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.subtotal);

  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);

  bool get isEmpty => items.isEmpty;

  int quantityOf(String menuItemId) => items
      .where((i) => i.menuItem.id == menuItemId)
      .fold(0, (s, i) => s + i.quantity);

  CartState copyWith({List<CartItem>? items, String? restaurantId}) {
    return CartState(
      items: items ?? this.items,
      restaurantId: restaurantId ?? this.restaurantId,
    );
  }
}

// ─── Cart Notifier (Riverpod 3.x) ────────────────────────────────

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() => const CartState();

  void addItem(MenuItem menuItem) {
    CartState current = state;

    // Clear cart if switching restaurant
    if (current.restaurantId != null &&
        current.restaurantId != menuItem.restaurantId) {
      current = const CartState();
    }

    final items = List<CartItem>.from(current.items);
    final idx = items.indexWhere((i) => i.menuItem.id == menuItem.id);

    if (idx >= 0) {
      items[idx] = items[idx].copyWith(quantity: items[idx].quantity + 1);
    } else {
      items.add(CartItem(menuItem: menuItem, quantity: 1));
    }

    state = current.copyWith(items: items, restaurantId: menuItem.restaurantId);
  }

  void removeItem(MenuItem menuItem) {
    final items = List<CartItem>.from(state.items);
    final idx = items.indexWhere((i) => i.menuItem.id == menuItem.id);
    if (idx < 0) return;

    if (items[idx].quantity <= 1) {
      items.removeAt(idx);
    } else {
      items[idx] = items[idx].copyWith(quantity: items[idx].quantity - 1);
    }

    state = state.copyWith(
      items: items,
      restaurantId: items.isEmpty ? null : state.restaurantId,
    );
  }

  void clearCart() => state = const CartState();
}

// ─── Provider ─────────────────────────────────────────────────────

final cartProvider = NotifierProvider<CartNotifier, CartState>(() {
  return CartNotifier();
});

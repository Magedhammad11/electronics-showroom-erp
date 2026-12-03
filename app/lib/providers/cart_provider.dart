import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart.dart';
import '../models/product.dart';
import 'auth_provider.dart';

/// Cart state (survives navigation; reset when the user changes).
class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    ref.watch(currentUserProvider.select((u) => u?.id));
    return const CartState();
  }

  void add(Product product, [int quantity = 1]) => state = state.add(product, quantity);

  void setQuantity(int productId, int quantity) =>
      state = state.setQuantity(productId, quantity);

  void increment(int productId) => state = state.increment(productId);

  void decrement(int productId) => state = state.decrement(productId);

  void remove(int productId) => state = state.remove(productId);

  void refreshProduct(Product product) => state = state.refreshProduct(product);

  void clear() => state = const CartState();
}

/// Technician order cart.
final technicianCartProvider = NotifierProvider<CartNotifier, CartState>(CartNotifier.new);

/// Point-of-sale cart.
final posCartProvider = NotifierProvider<CartNotifier, CartState>(CartNotifier.new);

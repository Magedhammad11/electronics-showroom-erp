import '../core/utils/json_utils.dart';
import 'product.dart';

/// One cart line. The price shown is the product's current selling price;
/// the final price is always computed by the backend.
class CartItem {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  double get lineTotal => product.sellingPrice * quantity;

  bool get exceedsAvailable => quantity > product.availableQuantity;

  CartItem copyWith({Product? product, int? quantity}) =>
      CartItem(product: product ?? this.product, quantity: quantity ?? this.quantity);

  Json toLine() => {'product_id': product.id, 'quantity': quantity};
}

/// Immutable cart state shared by the technician cart and the POS cart.
class CartState {
  const CartState({this.items = const []});

  final List<CartItem> items;

  bool get isEmpty => items.isEmpty;
  int get linesCount => items.length;
  int get totalQuantity => items.fold(0, (sum, i) => sum + i.quantity);

  /// Estimated subtotal (sum of price × qty).
  double get subtotal => items.fold(0, (sum, i) => sum + i.lineTotal);

  int quantityOf(int productId) {
    for (final i in items) {
      if (i.product.id == productId) return i.quantity;
    }
    return 0;
  }

  List<Json> toLines() => items.map((e) => e.toLine()).toList();

  CartState add(Product product, [int quantity = 1]) {
    if (quantity <= 0) return this;
    final index = items.indexWhere((i) => i.product.id == product.id);
    if (index == -1) {
      return CartState(items: [...items, CartItem(product: product, quantity: quantity)]);
    }
    final updated = [...items];
    final current = updated[index];
    updated[index] = current.copyWith(product: product, quantity: current.quantity + quantity);
    return CartState(items: updated);
  }

  CartState setQuantity(int productId, int quantity) {
    if (quantity <= 0) return remove(productId);
    return CartState(
      items: [
        for (final i in items)
          if (i.product.id == productId) i.copyWith(quantity: quantity) else i,
      ],
    );
  }

  CartState increment(int productId) => setQuantity(productId, quantityOf(productId) + 1);

  CartState decrement(int productId) => setQuantity(productId, quantityOf(productId) - 1);

  CartState remove(int productId) =>
      CartState(items: items.where((i) => i.product.id != productId).toList());

  /// Updates the cached product (e.g. after an `inventory.updated` event).
  CartState refreshProduct(Product product) => CartState(
    items: [
      for (final i in items)
        if (i.product.id == product.id) i.copyWith(product: product) else i,
    ],
  );
}

/// Estimated POS total = subtotal − discount (never below zero).
double estimatedTotal(double subtotal, double discount) {
  final d = discount.clamp(0, subtotal).toDouble();
  return subtotal - d;
}

import 'package:almas/features/pos/pos_providers.dart';
import 'package:almas/models/cart.dart';
import 'package:almas/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

Product _p(int id, double price, {int available = 10}) =>
    Product(id: id, name: 'P$id', code: 'C$id', sellingPrice: price, availableQuantity: available);

void main() {
  test('add merges lines and totals price × qty', () {
    var cart = const CartState();
    cart = cart.add(_p(1, 100)).add(_p(2, 50.5), 2).add(_p(1, 100));
    expect(cart.linesCount, 2);
    expect(cart.quantityOf(1), 2);
    expect(cart.totalQuantity, 4);
    expect(cart.subtotal, 301.0);
    expect(cart.toLines(), [
      {'product_id': 1, 'quantity': 2},
      {'product_id': 2, 'quantity': 2},
    ]);
  });

  test('increment / decrement / setQuantity / remove', () {
    var cart = const CartState().add(_p(1, 10));
    cart = cart.increment(1).increment(1);
    expect(cart.quantityOf(1), 3);
    cart = cart.decrement(1);
    expect(cart.quantityOf(1), 2);
    cart = cart.setQuantity(1, 7);
    expect(cart.subtotal, 70);
    cart = cart.setQuantity(1, 0);
    expect(cart.isEmpty, isTrue);
    cart = cart.add(_p(2, 5)).remove(2);
    expect(cart.isEmpty, isTrue);
  });

  test('flags lines exceeding available quantity', () {
    final cart = const CartState().add(_p(1, 10, available: 1), 3);
    expect(cart.items.single.exceedsAvailable, isTrue);
  });

  test('refreshProduct updates cached quantities/prices', () {
    final cart = const CartState().add(_p(1, 10)).refreshProduct(_p(1, 12, available: 2));
    expect(cart.subtotal, 12);
    expect(cart.items.single.product.availableQuantity, 2);
  });

  test('estimated POS total clamps the discount', () {
    expect(estimatedTotal(1200, 100), 1100);
    expect(estimatedTotal(100, 500), 0);
    expect(estimatedTotal(100, -5), 100);
  });

  test('POS form builds checkout body; discount only with pos.discount', () {
    final cart = const CartState().add(_p(1, 600), 2);
    const form = PosForm(customerName: ' عميل ', discount: 100, paymentMethod: 'instapay');
    final withDiscount = form.toInput(cart, allowDiscount: true).toJson();
    expect(withDiscount['discount'], 100);
    expect(withDiscount['customer_name'], 'عميل');
    expect(withDiscount['payment_method'], 'instapay');
    expect(withDiscount['items'], [
      {'product_id': 1, 'quantity': 2},
    ]);
    final withoutDiscount = form.toInput(cart, allowDiscount: false).toJson();
    expect(withoutDiscount.containsKey('discount'), isFalse);
    expect(withoutDiscount.containsKey('customer_phone'), isFalse);
  });
}

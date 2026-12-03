import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/app_constants.dart';
import '../../models/cart.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';

/// Checkout fields of the POS (kept across layout/tab switches).
class PosForm {
  const PosForm({
    this.customerName = '',
    this.customerPhone = '',
    this.discount = 0,
    this.paymentMethod = PaymentMethod.cash,
    this.notes = '',
  });

  final String customerName;
  final String customerPhone;
  final double discount;
  final String paymentMethod;
  final String notes;

  PosForm copyWith({
    String? customerName,
    String? customerPhone,
    double? discount,
    String? paymentMethod,
    String? notes,
  }) => PosForm(
    customerName: customerName ?? this.customerName,
    customerPhone: customerPhone ?? this.customerPhone,
    discount: discount ?? this.discount,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    notes: notes ?? this.notes,
  );

  /// Builds the checkout body. [allowDiscount] reflects `pos.discount`.
  PosCheckoutInput toInput(CartState cart, {required bool allowDiscount}) {
    String? opt(String v) => v.trim().isEmpty ? null : v.trim();
    return PosCheckoutInput(
      items: cart.toLines(),
      paymentMethod: paymentMethod,
      customerName: opt(customerName),
      customerPhone: opt(customerPhone),
      discount: allowDiscount && discount > 0 ? discount : null,
      notes: opt(notes),
    );
  }
}

class PosFormNotifier extends Notifier<PosForm> {
  @override
  PosForm build() {
    ref.watch(currentUserProvider.select((u) => u?.id));
    return const PosForm();
  }

  void update(PosForm Function(PosForm current) change) => state = change(state);

  void reset() => state = const PosForm();
}

final posFormProvider = NotifierProvider<PosFormNotifier, PosForm>(PosFormNotifier.new);

/// Idempotency scope of the POS checkout.
const posCheckoutScope = 'pos:checkout';

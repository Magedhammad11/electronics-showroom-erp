/// Inventory transaction types (docs/API.md §3 InventoryTransaction).
abstract final class InventoryTxType {
  static const stockIn = 'stock_in';
  static const adjustment = 'adjustment';
  static const reserve = 'reserve';
  static const release = 'release';
  static const deliver = 'deliver';
  static const sale = 'sale';
  static const saleReversal = 'sale_reversal';

  static const all = <String>[
    stockIn,
    adjustment,
    reserve,
    release,
    deliver,
    sale,
    saleReversal,
  ];
}

/// Payment methods – a text label only, no payment integration of any kind.
abstract final class PaymentMethod {
  static const cash = 'cash';
  static const instapay = 'instapay';
  static const all = <String>[cash, instapay];
}

abstract final class InvoiceSource {
  static const pos = 'pos';
  static const order = 'order';
  static const all = <String>[pos, order];
}

abstract final class InvoiceStatus {
  static const paid = 'paid';
  static const cancelled = 'cancelled';
  static const all = <String>[paid, cancelled];
}

abstract final class RecordStatus {
  static const active = 'active';
  static const inactive = 'inactive';
  static const all = <String>[active, inactive];
}

/// Report types that support `GET /reports/{type}/export`.
abstract final class ReportType {
  static const sales = 'sales';
  static const bestSelling = 'best-selling';
  static const lowStock = 'low-stock';
  static const inventoryMovement = 'inventory-movement';
  static const technicians = 'technicians';
  static const delivery = 'delivery';
}

abstract final class StorageKeys {
  static const authToken = 'almas.auth_token';
  static const pushToken = 'almas.push_token';
  static const locale = 'almas.locale';
  static const themeMode = 'almas.theme_mode';
}

abstract final class Breakpoints {
  /// NavigationRail / side menu from this width.
  static const wide = 900.0;

  /// Extended rail with labels.
  static const extended = 1240.0;
}

abstract final class AppDefaults {
  static const perPage = 20;
  static const maxPerPage = 100;
  static const searchDebounce = Duration(milliseconds: 400);
}

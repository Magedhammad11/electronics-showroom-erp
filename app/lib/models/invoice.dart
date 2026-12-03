import '../constants/app_constants.dart';
import '../core/utils/json_utils.dart';
import 'refs.dart';

/// docs/API.md §3 Invoice.
class Invoice {
  const Invoice({
    required this.id,
    required this.invoiceNumber,
    required this.source,
    this.orderId,
    this.orderNumber,
    this.customerName,
    this.customerPhone,
    this.subtotal = 0,
    this.discount = 0,
    this.total = 0,
    this.paymentMethod = PaymentMethod.cash,
    this.status = InvoiceStatus.paid,
    this.notes,
    this.createdBy,
    this.cancelledBy,
    this.cancelledAt,
    this.cancelReason,
    this.printCount = 0,
    this.items = const [],
    this.store,
    this.createdAt,
  });

  factory Invoice.fromJson(Json json) => Invoice(
    id: asInt(json['id']),
    invoiceNumber: asString(json['invoice_number']),
    source: asString(json['source'], InvoiceSource.pos),
    orderId: asIntOrNull(json['order_id']),
    orderNumber: asStringOrNull(json['order_number']),
    customerName: asStringOrNull(json['customer_name']),
    customerPhone: asStringOrNull(json['customer_phone']),
    subtotal: asDouble(json['subtotal']),
    discount: asDouble(json['discount']),
    total: asDouble(json['total']),
    paymentMethod: asString(json['payment_method'], PaymentMethod.cash),
    status: asString(json['status'], InvoiceStatus.paid),
    notes: asStringOrNull(json['notes']),
    createdBy: PersonRef.maybe(json['created_by']),
    cancelledBy: PersonRef.maybe(json['cancelled_by']),
    cancelledAt: asDate(json['cancelled_at']),
    cancelReason: asStringOrNull(json['cancel_reason']),
    printCount: asInt(json['print_count']),
    items: asList(json['items'], InvoiceItem.fromJson),
    store: json['store'] is Map ? StoreInfo.fromJson(asMap(json['store'])) : null,
    createdAt: asDate(json['created_at']),
  );

  final int id;
  final String invoiceNumber;
  final String source;
  final int? orderId;
  final String? orderNumber;
  final String? customerName;
  final String? customerPhone;
  final double subtotal;
  final double discount;
  final double total;
  final String paymentMethod;
  final String status;
  final String? notes;
  final PersonRef? createdBy;
  final PersonRef? cancelledBy;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final int printCount;
  final List<InvoiceItem> items;
  final StoreInfo? store;
  final DateTime? createdAt;

  bool get isCancelled => status == InvoiceStatus.cancelled;
}

class InvoiceItem {
  const InvoiceItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory InvoiceItem.fromJson(Json json) => InvoiceItem(
    id: asInt(json['id']),
    productId: asInt(json['product_id']),
    productName: asString(json['product_name']),
    productCode: asString(json['product_code']),
    quantity: asInt(json['quantity']),
    unitPrice: asDouble(json['unit_price']),
    totalPrice: asDouble(json['total_price']),
  );

  final int id;
  final int productId;
  final String productName;
  final String productCode;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
}

/// `invoice.store` – store info printed on the invoice.
class StoreInfo {
  const StoreInfo({required this.name, this.phone, this.address, this.taxNumber});

  factory StoreInfo.fromJson(Json json) => StoreInfo(
    name: asString(json['name']),
    phone: asStringOrNull(json['phone']),
    address: asStringOrNull(json['address']),
    taxNumber: asStringOrNull(json['tax_number']),
  );

  final String name;
  final String? phone;
  final String? address;
  final String? taxNumber;
}

/// Body of `POST /pos/checkout`.
class PosCheckoutInput {
  const PosCheckoutInput({
    required this.items,
    required this.paymentMethod,
    this.customerName,
    this.customerPhone,
    this.discount,
    this.notes,
  });

  /// `[{product_id, quantity}]`
  final List<Json> items;
  final String paymentMethod;
  final String? customerName;
  final String? customerPhone;
  final double? discount;
  final String? notes;

  Json toJson() => {
    'items': items,
    ...compactJson({
      'payment_method': paymentMethod,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'discount': (discount == null || discount == 0) ? null : discount,
      'notes': notes,
    }),
  };
}

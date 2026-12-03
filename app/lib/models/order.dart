import '../core/utils/json_utils.dart';
import 'refs.dart';

/// docs/API.md §3 Order. `items` and `history` are omitted in list responses.
class Order {
  const Order({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.customerName,
    required this.customerPhone,
    this.governorate = '',
    this.city = '',
    this.area = '',
    this.address = '',
    this.latitude,
    this.longitude,
    this.workDescription,
    this.notes,
    this.totalAmount = 0,
    this.itemsCount = 0,
    this.technician,
    this.delivery,
    this.approvedBy,
    this.approvedAt,
    this.rejectionReason,
    this.cancellationReason,
    this.cancelledBy,
    this.cancelledAt,
    this.assignedAt,
    this.deliveredAt,
    this.recipientName,
    this.deliveryProofUrl,
    this.signatureUrl,
    this.invoiceId,
    this.items = const [],
    this.history = const [],
    this.allowedActions = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory Order.fromJson(Json json) => Order(
    id: asInt(json['id']),
    orderNumber: asString(json['order_number']),
    status: asString(json['status']),
    customerName: asString(json['customer_name']),
    customerPhone: asString(json['customer_phone']),
    governorate: asString(json['governorate']),
    city: asString(json['city']),
    area: asString(json['area']),
    address: asString(json['address']),
    latitude: asDoubleOrNull(json['latitude']),
    longitude: asDoubleOrNull(json['longitude']),
    workDescription: asStringOrNull(json['work_description']),
    notes: asStringOrNull(json['notes']),
    totalAmount: asDouble(json['total_amount']),
    itemsCount: asInt(json['items_count']),
    technician: PersonRef.maybe(json['technician']),
    delivery: PersonRef.maybe(json['delivery']),
    approvedBy: PersonRef.maybe(json['approved_by']),
    approvedAt: asDate(json['approved_at']),
    rejectionReason: asStringOrNull(json['rejection_reason']),
    cancellationReason: asStringOrNull(json['cancellation_reason']),
    cancelledBy: PersonRef.maybe(json['cancelled_by']),
    cancelledAt: asDate(json['cancelled_at']),
    assignedAt: asDate(json['assigned_at']),
    deliveredAt: asDate(json['delivered_at']),
    recipientName: asStringOrNull(json['recipient_name']),
    deliveryProofUrl: asStringOrNull(json['delivery_proof_url']),
    signatureUrl: asStringOrNull(json['signature_url']),
    invoiceId: asIntOrNull(json['invoice_id']),
    items: asList(json['items'], OrderItem.fromJson),
    history: asList(json['history'], OrderHistoryEntry.fromJson),
    allowedActions: asStringList(json['allowed_actions']),
    createdAt: asDate(json['created_at']),
    updatedAt: asDate(json['updated_at']),
  );

  final int id;
  final String orderNumber;
  final String status;
  final String customerName;
  final String customerPhone;
  final String governorate;
  final String city;
  final String area;
  final String address;
  final double? latitude;
  final double? longitude;
  final String? workDescription;
  final String? notes;
  final double totalAmount;
  final int itemsCount;
  final PersonRef? technician;
  final PersonRef? delivery;
  final PersonRef? approvedBy;
  final DateTime? approvedAt;
  final String? rejectionReason;
  final String? cancellationReason;
  final PersonRef? cancelledBy;
  final DateTime? cancelledAt;
  final DateTime? assignedAt;
  final DateTime? deliveredAt;
  final String? recipientName;
  final String? deliveryProofUrl;
  final String? signatureUrl;
  final int? invoiceId;
  final List<OrderItem> items;
  final List<OrderHistoryEntry> history;
  final List<String> allowedActions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasLocation => latitude != null && longitude != null;

  bool can(String action) => allowedActions.contains(action);

  String get fullAddress => [governorate, city, area, address]
      .where((e) => e.trim().isNotEmpty)
      .join('، ');
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productCode,
    this.productImageUrl,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory OrderItem.fromJson(Json json) => OrderItem(
    id: asInt(json['id']),
    productId: asInt(json['product_id']),
    productName: asString(json['product_name']),
    productCode: asString(json['product_code']),
    productImageUrl: asStringOrNull(json['product_image_url']),
    quantity: asInt(json['quantity']),
    unitPrice: asDouble(json['unit_price']),
    totalPrice: asDouble(json['total_price']),
  );

  final int id;
  final int productId;
  final String productName;
  final String productCode;
  final String? productImageUrl;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
}

class OrderHistoryEntry {
  const OrderHistoryEntry({
    this.fromStatus,
    required this.toStatus,
    this.user,
    this.notes,
    this.createdAt,
  });

  factory OrderHistoryEntry.fromJson(Json json) => OrderHistoryEntry(
    fromStatus: asStringOrNull(json['from_status']),
    toStatus: asString(json['to_status']),
    user: PersonRef.maybe(json['user']),
    notes: asStringOrNull(json['notes']),
    createdAt: asDate(json['created_at']),
  );

  final String? fromStatus;
  final String toStatus;
  final PersonRef? user;
  final String? notes;
  final DateTime? createdAt;
}

/// Body of `POST /orders` (prices are taken by the backend).
class CreateOrderInput {
  const CreateOrderInput({
    required this.customerName,
    required this.customerPhone,
    required this.governorate,
    required this.city,
    required this.area,
    required this.address,
    required this.items,
    this.latitude,
    this.longitude,
    this.workDescription,
    this.notes,
  });

  final String customerName;
  final String customerPhone;
  final String governorate;
  final String city;
  final String area;
  final String address;
  final double? latitude;
  final double? longitude;
  final String? workDescription;
  final String? notes;

  /// `[{product_id, quantity}]`
  final List<OrderLineInput> items;

  Json toJson() => {
    ...compactJson({
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'governorate': governorate,
      'city': city,
      'area': area,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'work_description': workDescription,
      'notes': notes,
    }),
    'items': items.map((e) => e.toJson()).toList(),
  };
}

class OrderLineInput {
  const OrderLineInput({required this.productId, required this.quantity});

  final int productId;
  final int quantity;

  Json toJson() => {'product_id': productId, 'quantity': quantity};
}

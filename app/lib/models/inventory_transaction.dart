import '../core/utils/json_utils.dart';
import 'refs.dart';

/// docs/API.md §3 InventoryTransaction.
class InventoryTransaction {
  const InventoryTransaction({
    required this.id,
    required this.type,
    required this.quantity,
    this.product,
    this.user,
    this.orderId,
    this.orderNumber,
    this.invoiceId,
    this.invoiceNumber,
    this.availableBefore = 0,
    this.availableAfter = 0,
    this.reservedBefore = 0,
    this.reservedAfter = 0,
    this.soldBefore = 0,
    this.soldAfter = 0,
    this.notes,
    this.createdAt,
  });

  factory InventoryTransaction.fromJson(Json json) => InventoryTransaction(
    id: asInt(json['id']),
    product: NamedRef.maybe(json['product']),
    user: PersonRef.maybe(json['user']),
    orderId: asIntOrNull(json['order_id']),
    orderNumber: asStringOrNull(json['order_number']),
    invoiceId: asIntOrNull(json['invoice_id']),
    invoiceNumber: asStringOrNull(json['invoice_number']),
    type: asString(json['type']),
    quantity: asInt(json['quantity']),
    availableBefore: asInt(json['available_before']),
    availableAfter: asInt(json['available_after']),
    reservedBefore: asInt(json['reserved_before']),
    reservedAfter: asInt(json['reserved_after']),
    soldBefore: asInt(json['sold_before']),
    soldAfter: asInt(json['sold_after']),
    notes: asStringOrNull(json['notes']),
    createdAt: asDate(json['created_at']),
  );

  final int id;
  final NamedRef? product;
  final PersonRef? user;
  final int? orderId;
  final String? orderNumber;
  final int? invoiceId;
  final String? invoiceNumber;
  final String type;
  final int quantity;
  final int availableBefore;
  final int availableAfter;
  final int reservedBefore;
  final int reservedAfter;
  final int soldBefore;
  final int soldAfter;
  final String? notes;
  final DateTime? createdAt;
}

import '../core/utils/json_utils.dart';
import 'app_notification.dart';

/// Event names from docs/API.md §5.
abstract final class RealtimeEvents {
  static const notificationCreated = 'notification.created';
  static const orderCreated = 'order.created';
  static const orderUpdated = 'order.updated';
  static const inventoryUpdated = 'inventory.updated';

  static const orderEvents = {orderCreated, orderUpdated};
}

/// An application event received on a private channel.
class RealtimeEvent {
  const RealtimeEvent({required this.channel, required this.event, required this.data});

  final String channel;

  /// Event name without a leading `.` (Laravel `broadcastAs`).
  final String event;
  final Json data;

  bool get isOrderEvent => RealtimeEvents.orderEvents.contains(event);
  bool get isNotification => event == RealtimeEvents.notificationCreated;
  bool get isInventory => event == RealtimeEvents.inventoryUpdated;

  /// `order.created` / `order.updated` → `{ order: {id, order_number, status, ...} }`
  OrderEventPayload? get order {
    if (!isOrderEvent) return null;
    final raw = data['order'] is Map ? asMap(data['order']) : data;
    return OrderEventPayload.fromJson(raw);
  }

  /// `notification.created` → `{ notification }`
  AppNotification? get notification {
    if (!isNotification) return null;
    final raw = data['notification'] is Map ? asMap(data['notification']) : data;
    return AppNotification.fromJson(raw);
  }

  /// `inventory.updated` → `{product_id, available_quantity, reserved_quantity, sold_quantity}`
  InventoryEventPayload? get inventory =>
      isInventory ? InventoryEventPayload.fromJson(data) : null;
}

class OrderEventPayload {
  const OrderEventPayload({
    required this.id,
    required this.orderNumber,
    required this.status,
    this.technicianId,
    this.deliveryId,
    this.updatedAt,
  });

  factory OrderEventPayload.fromJson(Json json) => OrderEventPayload(
    id: asInt(json['id']),
    orderNumber: asString(json['order_number']),
    status: asString(json['status']),
    technicianId: asIntOrNull(json['technician_id']),
    deliveryId: asIntOrNull(json['delivery_id']),
    updatedAt: asDate(json['updated_at']),
  );

  final int id;
  final String orderNumber;
  final String status;
  final int? technicianId;
  final int? deliveryId;
  final DateTime? updatedAt;
}

class InventoryEventPayload {
  const InventoryEventPayload({
    required this.productId,
    required this.availableQuantity,
    this.reservedQuantity,
    this.soldQuantity,
  });

  factory InventoryEventPayload.fromJson(Json json) => InventoryEventPayload(
    productId: asInt(json['product_id']),
    availableQuantity: asInt(json['available_quantity']),
    reservedQuantity: asIntOrNull(json['reserved_quantity']),
    soldQuantity: asIntOrNull(json['sold_quantity']),
  );

  final int productId;
  final int availableQuantity;
  final int? reservedQuantity;
  final int? soldQuantity;
}

/// Order status strings exactly as defined in docs/API.md §3 (Order).
abstract final class OrderStatus {
  static const pendingApproval = 'pending_approval';
  static const approved = 'approved';
  static const preparing = 'preparing';
  static const readyForPickup = 'ready_for_pickup';
  static const assigned = 'assigned';
  static const received = 'received';
  static const outForDelivery = 'out_for_delivery';
  static const arrived = 'arrived';
  static const delivered = 'delivered';
  static const rejected = 'rejected';
  static const cancelled = 'cancelled';

  /// Ordered workflow (happy path).
  static const workflow = <String>[
    pendingApproval,
    approved,
    preparing,
    readyForPickup,
    assigned,
    received,
    outForDelivery,
    arrived,
    delivered,
  ];

  static const all = <String>[...workflow, rejected, cancelled];

  /// "In showroom" processing (approved → ready for pickup).
  static const processing = <String>[approved, preparing, readyForPickup];

  /// "In delivery" group used on dashboards: assigned+received+out_for_delivery+arrived.
  static const inDelivery = <String>[assigned, received, outForDelivery, arrived];

  static const closed = <String>[delivered, rejected, cancelled];

  static bool isFinal(String status) => closed.contains(status);
}

/// Delivery-status values accepted by `POST /orders/{id}/delivery-status`.
abstract final class DeliveryStatusValue {
  static const received = OrderStatus.received;
  static const outForDelivery = OrderStatus.outForDelivery;
  static const arrived = OrderStatus.arrived;
}

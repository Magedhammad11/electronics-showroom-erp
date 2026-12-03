/// `allowed_actions` values returned by the backend for an order.
/// The client renders buttons ONLY from this list.
abstract final class OrderAction {
  static const approve = 'approve';
  static const reject = 'reject';
  static const prepare = 'prepare';
  static const ready = 'ready';
  static const assignDelivery = 'assign_delivery';
  static const markReceived = 'mark_received';
  static const markOutForDelivery = 'mark_out_for_delivery';
  static const markArrived = 'mark_arrived';
  static const confirmDelivery = 'confirm_delivery';
  static const cancel = 'cancel';
  static const createInvoice = 'create_invoice';

  /// Display order of action buttons (primary actions first, cancel last).
  static const displayOrder = <String>[
    approve,
    prepare,
    ready,
    assignDelivery,
    markReceived,
    markOutForDelivery,
    markArrived,
    confirmDelivery,
    createInvoice,
    reject,
    cancel,
  ];

  static const destructive = <String>{reject, cancel};
}

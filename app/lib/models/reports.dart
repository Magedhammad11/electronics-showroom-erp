import '../core/utils/json_utils.dart';

/// `GET /reports/summary`.
class ReportSummary {
  const ReportSummary({
    this.salesTotal = 0,
    this.cashTotal = 0,
    this.instapayTotal = 0,
    this.invoicesCount = 0,
    this.discountTotal = 0,
    this.ordersTotal = 0,
    this.ordersDelivered = 0,
    this.ordersCancelled = 0,
    this.ordersRejected = 0,
    this.deliveredOrdersValue = 0,
  });

  factory ReportSummary.fromJson(Json json) => ReportSummary(
    salesTotal: asDouble(json['sales_total']),
    cashTotal: asDouble(json['cash_total']),
    instapayTotal: asDouble(json['instapay_total']),
    invoicesCount: asInt(json['invoices_count']),
    discountTotal: asDouble(json['discount_total']),
    ordersTotal: asInt(json['orders_total']),
    ordersDelivered: asInt(json['orders_delivered']),
    ordersCancelled: asInt(json['orders_cancelled']),
    ordersRejected: asInt(json['orders_rejected']),
    deliveredOrdersValue: asDouble(json['delivered_orders_value']),
  );

  final double salesTotal;
  final double cashTotal;
  final double instapayTotal;
  final int invoicesCount;
  final double discountTotal;
  final int ordersTotal;
  final int ordersDelivered;
  final int ordersCancelled;
  final int ordersRejected;
  final double deliveredOrdersValue;
}

/// `GET /reports/sales?group_by=day|month` item.
class SalesPoint {
  const SalesPoint({
    required this.period,
    this.invoicesCount = 0,
    this.total = 0,
    this.cashTotal = 0,
    this.instapayTotal = 0,
  });

  factory SalesPoint.fromJson(Json json) => SalesPoint(
    period: asString(json['period']),
    invoicesCount: asInt(json['invoices_count']),
    total: asDouble(json['total']),
    cashTotal: asDouble(json['cash_total']),
    instapayTotal: asDouble(json['instapay_total']),
  );

  final String period;
  final int invoicesCount;
  final double total;
  final double cashTotal;
  final double instapayTotal;
}

/// `GET /reports/best-selling` item.
class BestSellingItem {
  const BestSellingItem({
    required this.productId,
    required this.productName,
    required this.productCode,
    this.quantity = 0,
    this.revenue = 0,
  });

  factory BestSellingItem.fromJson(Json json) => BestSellingItem(
    productId: asInt(json['product_id']),
    productName: asString(json['product_name']),
    productCode: asString(json['product_code']),
    quantity: asInt(json['quantity']),
    revenue: asDouble(json['revenue']),
  );

  final int productId;
  final String productName;
  final String productCode;
  final int quantity;
  final double revenue;
}

/// `GET /reports/inventory-movement` item.
class InventoryMovementItem {
  const InventoryMovementItem({
    required this.type,
    this.transactionsCount = 0,
    this.totalQuantity = 0,
  });

  factory InventoryMovementItem.fromJson(Json json) => InventoryMovementItem(
    type: asString(json['type']),
    transactionsCount: asInt(json['transactions_count']),
    totalQuantity: asInt(json['total_quantity']),
  );

  final String type;
  final int transactionsCount;
  final int totalQuantity;
}

/// `GET /reports/technicians` item.
class TechnicianPerformance {
  const TechnicianPerformance({
    required this.userId,
    required this.name,
    this.ordersTotal = 0,
    this.delivered = 0,
    this.rejected = 0,
    this.cancelled = 0,
    this.deliveredValue = 0,
  });

  factory TechnicianPerformance.fromJson(Json json) => TechnicianPerformance(
    userId: asInt(json['user_id']),
    name: asString(json['name']),
    ordersTotal: asInt(json['orders_total']),
    delivered: asInt(json['delivered']),
    rejected: asInt(json['rejected']),
    cancelled: asInt(json['cancelled']),
    deliveredValue: asDouble(json['delivered_value']),
  );

  final int userId;
  final String name;
  final int ordersTotal;
  final int delivered;
  final int rejected;
  final int cancelled;
  final double deliveredValue;
}

/// `GET /reports/delivery` item.
class DeliveryPerformance {
  const DeliveryPerformance({
    required this.userId,
    required this.name,
    this.assignedTotal = 0,
    this.delivered = 0,
    this.inProgress = 0,
    this.avgDeliveryMinutes,
  });

  factory DeliveryPerformance.fromJson(Json json) => DeliveryPerformance(
    userId: asInt(json['user_id']),
    name: asString(json['name']),
    assignedTotal: asInt(json['assigned_total']),
    delivered: asInt(json['delivered']),
    inProgress: asInt(json['in_progress']),
    avgDeliveryMinutes: asDoubleOrNull(json['avg_delivery_minutes']),
  );

  final int userId;
  final String name;
  final int assignedTotal;
  final int delivered;
  final int inProgress;
  final double? avgDeliveryMinutes;
}

/// Date range used by every report (`from`, `to` as YYYY-MM-DD).
class ReportRange {
  const ReportRange({required this.from, required this.to});

  factory ReportRange.thisMonth([DateTime? now]) {
    final n = now ?? DateTime.now();
    return ReportRange(from: DateTime(n.year, n.month, 1), to: DateTime(n.year, n.month, n.day));
  }

  final DateTime from;
  final DateTime to;

  @override
  bool operator ==(Object other) =>
      other is ReportRange && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

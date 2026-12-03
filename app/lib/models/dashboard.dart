import '../constants/order_status.dart';
import '../core/utils/json_utils.dart';
import 'order.dart';
import 'product.dart';

/// `GET /dashboard/manager`.
class ManagerDashboard {
  const ManagerDashboard({
    this.productsCount = 0,
    this.totalAvailable = 0,
    this.totalReserved = 0,
    this.totalSold = 0,
    this.salesTotal = 0,
    this.salesToday = 0,
    this.invoicesToday = 0,
    this.ordersTotal = 0,
    this.ordersByStatus = const {},
    this.lowStockCount = 0,
    this.lowStockProducts = const [],
    this.recentOrders = const [],
  });

  factory ManagerDashboard.fromJson(Json json) => ManagerDashboard(
    productsCount: asInt(json['products_count']),
    totalAvailable: asInt(json['total_available']),
    totalReserved: asInt(json['total_reserved']),
    totalSold: asInt(json['total_sold']),
    salesTotal: asDouble(json['sales_total']),
    salesToday: asDouble(json['sales_today']),
    invoicesToday: asInt(json['invoices_today']),
    ordersTotal: asInt(json['orders_total']),
    ordersByStatus: asIntMap(json['orders_by_status']),
    lowStockCount: asInt(json['low_stock_count']),
    lowStockProducts: asList(json['low_stock_products'], Product.fromJson),
    recentOrders: asList(json['recent_orders'], Order.fromJson),
  );

  final int productsCount;
  final int totalAvailable;
  final int totalReserved;
  final int totalSold;
  final double salesTotal;
  final double salesToday;
  final int invoicesToday;
  final int ordersTotal;
  final Map<String, int> ordersByStatus;
  final int lowStockCount;
  final List<Product> lowStockProducts;
  final List<Order> recentOrders;

  int count(String status) => ordersByStatus[status] ?? 0;

  int sum(Iterable<String> statuses) =>
      statuses.fold(0, (acc, s) => acc + count(s));

  /// "New" = pending_approval.
  int get newOrders => count(OrderStatus.pendingApproval);

  /// "Preparing" = approved + preparing + ready_for_pickup.
  int get preparingOrders => sum(OrderStatus.processing);

  /// "In delivery" = assigned + received + out_for_delivery + arrived.
  int get inDeliveryOrders => sum(OrderStatus.inDelivery);
}

/// `GET /dashboard/technician` and `GET /dashboard/delivery`.
class RoleDashboard {
  const RoleDashboard({
    this.ordersTotal = 0,
    this.ordersByStatus = const {},
    this.recentOrders = const [],
    this.deliveredToday,
  });

  factory RoleDashboard.fromJson(Json json) => RoleDashboard(
    ordersTotal: asInt(json['orders_total']),
    ordersByStatus: asIntMap(json['orders_by_status']),
    recentOrders: asList(json['recent_orders'], Order.fromJson),
    deliveredToday: asIntOrNull(json['delivered_today']),
  );

  final int ordersTotal;
  final Map<String, int> ordersByStatus;
  final List<Order> recentOrders;

  /// Delivery dashboard only.
  final int? deliveredToday;

  int count(String status) => ordersByStatus[status] ?? 0;

  int sum(Iterable<String> statuses) =>
      statuses.fold(0, (acc, s) => acc + count(s));
}

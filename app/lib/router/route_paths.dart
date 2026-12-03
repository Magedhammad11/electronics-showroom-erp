import '../constants/permissions.dart';
import '../constants/roles.dart';
import '../models/user.dart';

/// All route paths.
abstract final class RoutePaths {
  static const splash = '/splash';
  static const login = '/login';

  static const manager = '/manager';
  static const technician = '/technician';
  static const delivery = '/delivery';

  // Manager / Super Admin.
  static const managerDashboard = '/manager/dashboard';
  static const managerOrders = '/manager/orders';
  static const managerPos = '/manager/pos';
  static const managerProducts = '/manager/products';
  static const managerCategories = '/manager/categories';
  static const managerInventory = '/manager/inventory';
  static const managerTransactions = '/manager/inventory/transactions';
  static const managerInvoices = '/manager/invoices';
  static const managerReports = '/manager/reports';
  static const managerUsers = '/manager/users';
  static const managerRoles = '/manager/roles';
  static const managerSettings = '/manager/settings';
  static const managerAudit = '/manager/audit-logs';

  // Technician.
  static const technicianHome = '/technician/home';
  static const technicianCatalog = '/technician/catalog';
  static const technicianCart = '/technician/cart';
  static const technicianCheckout = '/technician/cart/checkout';
  static const technicianOrders = '/technician/orders';

  // Delivery.
  static const deliveryHome = '/delivery/home';
  static const deliveryOrders = '/delivery/orders';

  static String areaRoot(AppArea area) => switch (area) {
    AppArea.manager => manager,
    AppArea.technician => technician,
    AppArea.delivery => delivery,
  };

  static String ordersFor(AppArea area) => switch (area) {
    AppArea.manager => managerOrders,
    AppArea.technician => technicianOrders,
    AppArea.delivery => deliveryOrders,
  };

  static String orderDetail(AppArea area, int id) => '${ordersFor(area)}/$id';
  static String confirmDelivery(AppArea area, int id) => '${ordersFor(area)}/$id/confirm';
  static String productDetail(int id) => '$managerProducts/$id';
  static String productEdit(int id) => '$managerProducts/$id/edit';
  static const productNew = '$managerProducts/new';
  static String invoiceDetail(int id) => '$managerInvoices/$id';
  static const userNew = '$managerUsers/new';
  static String userEdit(int id) => '$managerUsers/$id/edit';
  static String notificationsFor(AppArea area) => '${areaRoot(area)}/notifications';
  static String profileFor(AppArea area) => '${areaRoot(area)}/profile';
  static String passwordFor(AppArea area) => '${areaRoot(area)}/profile/password';

  /// Area of a user: by `role.name` first, then by permissions (custom roles).
  static AppArea? areaForUser(User user) {
    switch (user.roleName) {
      case RoleNames.superAdmin:
      case RoleNames.manager:
        return AppArea.manager;
      case RoleNames.technician:
        return AppArea.technician;
      case RoleNames.delivery:
        return AppArea.delivery;
    }
    if (user.canAny(const [Permissions.dashboardManager, Permissions.ordersViewAll])) {
      return AppArea.manager;
    }
    if (user.can(Permissions.ordersDeliver)) return AppArea.delivery;
    if (user.can(Permissions.ordersCreate)) return AppArea.technician;
    return null;
  }

  static AppArea areaOf(User user) => areaForUser(user) ?? AppArea.technician;

  static AppArea? areaOfLocation(String path) {
    bool under(String root) => path == root || path.startsWith('$root/');
    if (under(manager)) return AppArea.manager;
    if (under(technician)) return AppArea.technician;
    if (under(delivery)) return AppArea.delivery;
    return null;
  }
}

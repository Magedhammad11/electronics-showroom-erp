/// Permission names from docs/API.md §6.
abstract final class Permissions {
  static const usersManage = 'users.manage';
  static const rolesManage = 'roles.manage';
  static const auditView = 'audit.view';
  static const settingsManage = 'settings.manage';
  static const dashboardManager = 'dashboard.manager';
  static const categoriesView = 'categories.view';
  static const categoriesManage = 'categories.manage';
  static const productsView = 'products.view';
  static const productsManage = 'products.manage';
  static const inventoryView = 'inventory.view';
  static const inventoryManage = 'inventory.manage';
  static const inventoryAdjust = 'inventory.adjust';
  static const ordersCreate = 'orders.create';
  static const ordersViewAll = 'orders.view_all';
  static const ordersApprove = 'orders.approve';
  static const ordersProcess = 'orders.process';
  static const ordersAssignDelivery = 'orders.assign_delivery';
  static const ordersCancel = 'orders.cancel';
  static const ordersDeliver = 'orders.deliver';
  static const posSell = 'pos.sell';
  static const posDiscount = 'pos.discount';
  static const invoicesView = 'invoices.view';
  static const invoicesCreate = 'invoices.create';
  static const invoicesCancel = 'invoices.cancel';
  static const reportsView = 'reports.view';
}

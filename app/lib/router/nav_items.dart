import 'package:material_ui/material_ui.dart';

import '../constants/permissions.dart';
import '../constants/roles.dart';
import '../localization/l10n.dart';
import '../models/user.dart';
import 'route_paths.dart';

/// A navigation destination of a role shell.
class NavItem {
  const NavItem({
    required this.path,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.permission,
  });

  final String path;
  final IconData icon;
  final IconData selectedIcon;
  final String Function(AppLocalizations l) label;
  final String? permission;
}

final _managerItems = <NavItem>[
  NavItem(
    path: RoutePaths.managerDashboard,
    icon: Icons.space_dashboard_outlined,
    selectedIcon: Icons.space_dashboard,
    label: (l) => l.navDashboard,
    permission: Permissions.dashboardManager,
  ),
  NavItem(
    path: RoutePaths.managerOrders,
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
    label: (l) => l.navOrders,
    permission: Permissions.ordersViewAll,
  ),
  NavItem(
    path: RoutePaths.managerPos,
    icon: Icons.point_of_sale_outlined,
    selectedIcon: Icons.point_of_sale,
    label: (l) => l.navPos,
    permission: Permissions.posSell,
  ),
  NavItem(
    path: RoutePaths.managerProducts,
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2,
    label: (l) => l.navProducts,
    permission: Permissions.productsView,
  ),
  NavItem(
    path: RoutePaths.managerCategories,
    icon: Icons.category_outlined,
    selectedIcon: Icons.category,
    label: (l) => l.navCategories,
    permission: Permissions.categoriesView,
  ),
  NavItem(
    path: RoutePaths.managerInventory,
    icon: Icons.warehouse_outlined,
    selectedIcon: Icons.warehouse,
    label: (l) => l.navInventory,
    permission: Permissions.inventoryView,
  ),
  NavItem(
    path: RoutePaths.managerInvoices,
    icon: Icons.request_quote_outlined,
    selectedIcon: Icons.request_quote,
    label: (l) => l.navInvoices,
    permission: Permissions.invoicesView,
  ),
  NavItem(
    path: RoutePaths.managerReports,
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights,
    label: (l) => l.navReports,
    permission: Permissions.reportsView,
  ),
  NavItem(
    path: RoutePaths.managerUsers,
    icon: Icons.group_outlined,
    selectedIcon: Icons.group,
    label: (l) => l.navUsers,
    permission: Permissions.usersManage,
  ),
  NavItem(
    path: RoutePaths.managerRoles,
    icon: Icons.admin_panel_settings_outlined,
    selectedIcon: Icons.admin_panel_settings,
    label: (l) => l.navRoles,
    permission: Permissions.rolesManage,
  ),
  NavItem(
    path: RoutePaths.managerSettings,
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
    label: (l) => l.navSettings,
    permission: Permissions.settingsManage,
  ),
  NavItem(
    path: RoutePaths.managerAudit,
    icon: Icons.history_edu_outlined,
    selectedIcon: Icons.history_edu,
    label: (l) => l.navAuditLogs,
    permission: Permissions.auditView,
  ),
];

final _technicianItems = <NavItem>[
  NavItem(
    path: RoutePaths.technicianHome,
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
    label: (l) => l.navHome,
  ),
  NavItem(
    path: RoutePaths.technicianCatalog,
    icon: Icons.storefront_outlined,
    selectedIcon: Icons.storefront,
    label: (l) => l.navCatalog,
  ),
  NavItem(
    path: RoutePaths.technicianCart,
    icon: Icons.shopping_cart_outlined,
    selectedIcon: Icons.shopping_cart,
    label: (l) => l.navCart,
  ),
  NavItem(
    path: RoutePaths.technicianOrders,
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
    label: (l) => l.navMyOrders,
  ),
  NavItem(
    path: RoutePaths.profileFor(AppArea.technician),
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    label: (l) => l.profile,
  ),
];

final _deliveryItems = <NavItem>[
  NavItem(
    path: RoutePaths.deliveryHome,
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
    label: (l) => l.navHome,
  ),
  NavItem(
    path: RoutePaths.deliveryOrders,
    icon: Icons.local_shipping_outlined,
    selectedIcon: Icons.local_shipping,
    label: (l) => l.navMyDeliveries,
  ),
  NavItem(
    path: RoutePaths.notificationsFor(AppArea.delivery),
    icon: Icons.notifications_outlined,
    selectedIcon: Icons.notifications,
    label: (l) => l.notifications,
  ),
  NavItem(
    path: RoutePaths.profileFor(AppArea.delivery),
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    label: (l) => l.profile,
  ),
];

List<NavItem> navItemsFor(AppArea area, User user) {
  final items = switch (area) {
    AppArea.manager => _managerItems,
    AppArea.technician => _technicianItems,
    AppArea.delivery => _deliveryItems,
  };
  return items.where((i) => i.permission == null || user.can(i.permission!)).toList();
}

/// Index of the item matching [location] (longest prefix), or -1.
int selectedNavIndex(List<NavItem> items, String location) {
  var best = -1;
  var bestLength = -1;
  for (var i = 0; i < items.length; i++) {
    final p = items[i].path;
    if ((location == p || location.startsWith('$p/')) && p.length > bestLength) {
      best = i;
      bestLength = p.length;
    }
  }
  return best;
}

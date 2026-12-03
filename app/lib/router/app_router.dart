import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/roles.dart';
import '../features/authentication/change_password_screen.dart';
import '../features/authentication/login_screen.dart';
import '../features/authentication/profile_screen.dart';
import '../features/authentication/splash_screen.dart';
import '../features/delivery/confirm_delivery_screen.dart';
import '../features/delivery/delivery_home_screen.dart';
import '../features/delivery/delivery_orders_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/inventory/transactions_screen.dart';
import '../features/invoices/invoice_detail_screen.dart';
import '../features/invoices/invoices_screen.dart';
import '../features/manager/manager_dashboard_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/orders/order_detail_screen.dart';
import '../features/orders/orders_screen.dart';
import '../features/pos/pos_screen.dart';
import '../features/products/categories_screen.dart';
import '../features/products/product_detail_screen.dart';
import '../features/products/product_form_screen.dart';
import '../features/products/products_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/audit_logs_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/technician/cart_screen.dart';
import '../features/technician/catalog_screen.dart';
import '../features/technician/create_order_screen.dart';
import '../features/technician/my_orders_screen.dart';
import '../features/technician/technician_home_screen.dart';
import '../features/users/roles_screen.dart';
import '../features/users/user_form_screen.dart';
import '../features/users/users_screen.dart';
import '../localization/l10n.dart';
import '../providers/auth_provider.dart';
import '../shared/layout/app_shell.dart';
import 'route_guard.dart';
import 'route_paths.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen<AuthState>(authControllerProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: RoutePaths.splash,
    refreshListenable: refresh,
    redirect: (context, state) => resolveRedirect(ref.read(authControllerProvider), state.uri),
    errorBuilder: (context, state) => const _NotFoundScreen(),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => RoutePaths.splash),
      GoRoute(path: RoutePaths.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: RoutePaths.login, builder: (_, _) => const LoginScreen()),
      _shell(AppArea.manager, _managerRoutes()),
      _shell(AppArea.technician, _technicianRoutes()),
      _shell(AppArea.delivery, _deliveryRoutes()),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

ShellRoute _shell(AppArea area, List<RouteBase> routes) => ShellRoute(
  builder: (context, state, child) => AppShell(area: area, location: state.uri.path, child: child),
  routes: [...routes, ..._commonRoutes(area)],
);

/// Top-level shell destinations switch without animation.
Page<void> _tab(GoRouterState state, Widget child) => NoTransitionPage<void>(key: state.pageKey, child: child);

int _id(GoRouterState state, [String name = 'id']) =>
    int.tryParse(state.pathParameters[name] ?? '') ?? 0;

List<RouteBase> _commonRoutes(AppArea area) => [
  GoRoute(
    path: RoutePaths.notificationsFor(area),
    pageBuilder: (_, s) => _tab(s, NotificationsScreen(area: area)),
  ),
  GoRoute(
    path: RoutePaths.profileFor(area),
    pageBuilder: (_, s) => _tab(s, const ProfileScreen()),
    routes: [GoRoute(path: 'password', builder: (_, _) => const ChangePasswordScreen())],
  ),
];

GoRoute _ordersRoute(AppArea area, Widget list) => GoRoute(
  path: RoutePaths.ordersFor(area),
  pageBuilder: (_, s) => _tab(s, list),
  routes: [
    GoRoute(
      path: ':id',
      builder: (_, s) => OrderDetailScreen(orderId: _id(s), area: area),
      routes: [
        GoRoute(
          path: 'confirm',
          builder: (_, s) => ConfirmDeliveryScreen(orderId: _id(s), area: area),
        ),
      ],
    ),
  ],
);

List<RouteBase> _managerRoutes() => [
  GoRoute(
    path: RoutePaths.managerDashboard,
    pageBuilder: (_, s) => _tab(s, const ManagerDashboardScreen()),
  ),
  _ordersRoute(AppArea.manager, const OrdersScreen()),
  GoRoute(path: RoutePaths.managerPos, pageBuilder: (_, s) => _tab(s, const PosScreen())),
  GoRoute(
    path: RoutePaths.managerProducts,
    pageBuilder: (_, s) => _tab(s, const ProductsScreen()),
    routes: [
      GoRoute(path: 'new', builder: (_, _) => const ProductFormScreen()),
      GoRoute(
        path: ':id',
        builder: (_, s) => ProductDetailScreen(productId: _id(s)),
        routes: [
          GoRoute(path: 'edit', builder: (_, s) => ProductFormScreen(productId: _id(s))),
        ],
      ),
    ],
  ),
  GoRoute(
    path: RoutePaths.managerCategories,
    pageBuilder: (_, s) => _tab(s, const CategoriesScreen()),
  ),
  GoRoute(
    path: RoutePaths.managerInventory,
    pageBuilder: (_, s) => _tab(s, const InventoryScreen()),
    routes: [GoRoute(path: 'transactions', builder: (_, _) => const TransactionsScreen())],
  ),
  GoRoute(
    path: RoutePaths.managerInvoices,
    pageBuilder: (_, s) => _tab(s, const InvoicesScreen()),
    routes: [
      GoRoute(path: ':id', builder: (_, s) => InvoiceDetailScreen(invoiceId: _id(s))),
    ],
  ),
  GoRoute(path: RoutePaths.managerReports, pageBuilder: (_, s) => _tab(s, const ReportsScreen())),
  GoRoute(
    path: RoutePaths.managerUsers,
    pageBuilder: (_, s) => _tab(s, const UsersScreen()),
    routes: [
      GoRoute(path: 'new', builder: (_, _) => const UserFormScreen()),
      GoRoute(path: ':id/edit', builder: (_, s) => UserFormScreen(userId: _id(s))),
    ],
  ),
  GoRoute(path: RoutePaths.managerRoles, pageBuilder: (_, s) => _tab(s, const RolesScreen())),
  GoRoute(
    path: RoutePaths.managerSettings,
    pageBuilder: (_, s) => _tab(s, const SettingsScreen()),
  ),
  GoRoute(path: RoutePaths.managerAudit, pageBuilder: (_, s) => _tab(s, const AuditLogsScreen())),
];

List<RouteBase> _technicianRoutes() => [
  GoRoute(
    path: RoutePaths.technicianHome,
    pageBuilder: (_, s) => _tab(s, const TechnicianHomeScreen()),
  ),
  GoRoute(
    path: RoutePaths.technicianCatalog,
    pageBuilder: (_, s) => _tab(s, const CatalogScreen()),
  ),
  GoRoute(
    path: RoutePaths.technicianCart,
    pageBuilder: (_, s) => _tab(s, const CartScreen()),
    routes: [GoRoute(path: 'checkout', builder: (_, _) => const CreateOrderScreen())],
  ),
  _ordersRoute(AppArea.technician, const MyOrdersScreen()),
];

List<RouteBase> _deliveryRoutes() => [
  GoRoute(
    path: RoutePaths.deliveryHome,
    pageBuilder: (_, s) => _tab(s, const DeliveryHomeScreen()),
  ),
  _ordersRoute(AppArea.delivery, const DeliveryOrdersScreen()),
];

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.notFoundTitle)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_off_outlined, size: 64),
            const SizedBox(height: 12),
            Text(l.notFoundMessage),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => context.go('/'), child: Text(l.goHome)),
          ],
        ),
      ),
    );
  }
}

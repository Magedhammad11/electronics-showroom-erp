import 'package:almas/models/user.dart';
import 'package:almas/providers/auth_provider.dart';
import 'package:almas/router/route_guard.dart';
import 'package:almas/router/route_paths.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

const _managerPerms = [
  'users.manage',
  'settings.manage',
  'dashboard.manager',
  'categories.view',
  'products.view',
  'categories.manage',
  'products.manage',
  'inventory.view',
  'inventory.manage',
  'inventory.adjust',
  'orders.view_all',
  'orders.approve',
  'orders.process',
  'orders.assign_delivery',
  'orders.cancel',
  'pos.sell',
  'pos.discount',
  'invoices.view',
  'invoices.create',
  'invoices.cancel',
  'reports.view',
];

AuthState _auth(String role, List<String> perms) =>
    AuthState.authenticated(User.fromJson(userJson(role: role, permissions: perms)));

String? _go(AuthState auth, String location) => resolveRedirect(auth, Uri.parse(location));

void main() {
  group('session states', () {
    test('unknown session → splash keeping the deep link', () {
      expect(_go(const AuthState.unknown(), '/splash'), isNull);
      expect(_go(const AuthState.unknown(), '/manager/orders/5'), '/splash?from=%2Fmanager%2Forders%2F5');
      expect(_go(const AuthState.unknown(), '/'), '/splash');
    });

    test('logged out → login', () {
      expect(_go(const AuthState.unauthenticated(), '/login'), isNull);
      expect(_go(const AuthState.unauthenticated(), '/technician/home'), '/login?from=%2Ftechnician%2Fhome');
      expect(_go(const AuthState.unauthenticated(), '/splash?from=/manager/orders'), '/login?from=%2Fmanager%2Forders');
      expect(_go(const AuthState.unauthenticated(), '/splash'), '/login');
    });
  });

  group('role homes', () {
    test('super_admin and manager → /manager/dashboard', () {
      expect(_go(_auth('super_admin', [..._managerPerms, 'roles.manage', 'audit.view']), '/login'), RoutePaths.managerDashboard);
      expect(_go(_auth('manager', _managerPerms), '/splash'), RoutePaths.managerDashboard);
    });

    test('technician → /technician/home', () {
      expect(_go(_auth('technician', ['products.view', 'orders.create']), '/login'), RoutePaths.technicianHome);
    });

    test('delivery → /delivery/home', () {
      expect(_go(_auth('delivery', ['orders.deliver']), '/'), RoutePaths.deliveryHome);
    });

    test('custom role falls back to permissions', () {
      expect(_go(_auth('cashier', ['orders.deliver']), '/login'), RoutePaths.deliveryHome);
      expect(_go(_auth('cashier', ['pos.sell', 'orders.view_all']), '/login'), RoutePaths.managerOrders);
    });

    test('user without any area stays on login', () {
      expect(_go(_auth('guest', const []), '/login'), isNull);
      expect(_go(_auth('guest', const []), '/manager/dashboard'), '/login');
    });
  });

  group('guards', () {
    test('deep link restored after login when allowed', () {
      expect(_go(_auth('manager', _managerPerms), '/login?from=/manager/orders/5'), '/manager/orders/5');
      expect(_go(_auth('technician', ['orders.create']), '/login?from=/manager/orders/5'), RoutePaths.technicianHome);
    });

    test('wrong area redirects to the role home', () {
      expect(_go(_auth('technician', ['orders.create']), '/manager/orders'), RoutePaths.technicianHome);
      expect(_go(_auth('delivery', ['orders.deliver']), '/technician/cart'), RoutePaths.deliveryHome);
      expect(_go(_auth('manager', _managerPerms), '/delivery/orders/3'), RoutePaths.managerDashboard);
    });

    test('allowed deep paths pass', () {
      expect(_go(_auth('manager', _managerPerms), '/manager/orders/55'), isNull);
      expect(_go(_auth('delivery', ['orders.deliver']), '/delivery/orders/7/confirm'), isNull);
      expect(_go(_auth('technician', ['orders.create']), '/technician/cart/checkout'), isNull);
    });

    test('manager-area permissions are enforced', () {
      final manager = _auth('manager', _managerPerms);
      expect(_go(manager, '/manager/roles'), RoutePaths.managerDashboard);
      expect(_go(manager, '/manager/audit-logs'), RoutePaths.managerDashboard);
      expect(_go(manager, '/manager/users'), isNull);
      final admin = _auth('super_admin', [..._managerPerms, 'roles.manage', 'audit.view']);
      expect(_go(admin, '/manager/roles'), isNull);
    });

    test('area root goes home', () {
      expect(_go(_auth('manager', _managerPerms), '/manager'), RoutePaths.managerDashboard);
    });
  });

  test('requiredPermissionFor uses the longest prefix', () {
    expect(requiredPermissionFor('/manager/products/new'), 'products.manage');
    expect(requiredPermissionFor('/manager/products/3'), 'products.view');
    expect(requiredPermissionFor('/manager/inventory/transactions'), 'inventory.view');
    expect(requiredPermissionFor('/technician/home'), isNull);
  });
}

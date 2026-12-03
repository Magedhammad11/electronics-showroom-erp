import '../constants/permissions.dart';
import '../constants/roles.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import 'route_paths.dart';

/// Permission needed per manager-area path prefix (longest prefix wins).
const managerRoutePermissions = <String, String>{
  RoutePaths.managerDashboard: Permissions.dashboardManager,
  RoutePaths.managerOrders: Permissions.ordersViewAll,
  RoutePaths.managerPos: Permissions.posSell,
  RoutePaths.managerProducts: Permissions.productsView,
  RoutePaths.productNew: Permissions.productsManage,
  RoutePaths.managerCategories: Permissions.categoriesView,
  RoutePaths.managerInventory: Permissions.inventoryView,
  RoutePaths.managerInvoices: Permissions.invoicesView,
  RoutePaths.managerReports: Permissions.reportsView,
  RoutePaths.managerUsers: Permissions.usersManage,
  RoutePaths.managerRoles: Permissions.rolesManage,
  RoutePaths.managerSettings: Permissions.settingsManage,
  RoutePaths.managerAudit: Permissions.auditView,
};

/// Order in which the manager home page is chosen.
const _managerHomeCandidates = <String>[
  RoutePaths.managerDashboard,
  RoutePaths.managerOrders,
  RoutePaths.managerPos,
  RoutePaths.managerProducts,
  RoutePaths.managerInvoices,
  RoutePaths.managerReports,
  RoutePaths.managerInventory,
  RoutePaths.managerCategories,
  RoutePaths.managerUsers,
  RoutePaths.managerSettings,
];

String? requiredPermissionFor(String path) {
  String? best;
  for (final prefix in managerRoutePermissions.keys) {
    if (path == prefix || path.startsWith('$prefix/')) {
      if (best == null || prefix.length > best.length) best = prefix;
    }
  }
  return best == null ? null : managerRoutePermissions[best];
}

/// Landing page for a user, or null when the user has no usable area.
String? homeFor(User user) {
  final area = RoutePaths.areaForUser(user);
  switch (area) {
    case AppArea.manager:
      for (final path in _managerHomeCandidates) {
        final perm = managerRoutePermissions[path];
        if (perm == null || user.can(perm)) return path;
      }
      return RoutePaths.managerDashboard;
    case AppArea.technician:
      return RoutePaths.technicianHome;
    case AppArea.delivery:
      return RoutePaths.deliveryHome;
    case null:
      return null;
  }
}

/// Whether [user] may open [path] (area + permission).
bool canAccess(User user, String path) {
  final area = RoutePaths.areaOfLocation(path);
  if (area == null || area != RoutePaths.areaForUser(user)) return false;
  final root = RoutePaths.areaRoot(area);
  if (path == root || path == '$root/') return false;
  final perm = requiredPermissionFor(path);
  return perm == null || user.can(perm);
}

/// GoRouter redirect (pure, unit-tested):
/// - unknown session → splash (keeps the deep link in `from`),
/// - logged out → login,
/// - logged in → role home; wrong area / missing permission → role home.
String? resolveRedirect(AuthState auth, Uri uri) {
  final path = uri.path;
  final atSplash = path == RoutePaths.splash;
  final atLogin = path == RoutePaths.login;

  switch (auth.status) {
    case AuthStatus.unknown:
      if (atSplash) return null;
      return _withFrom(RoutePaths.splash, _deepTarget(uri));
    case AuthStatus.unauthenticated:
      if (atLogin) return null;
      final from = atSplash ? uri.queryParameters['from'] : _deepTarget(uri);
      return _withFrom(RoutePaths.login, from);
    case AuthStatus.authenticated:
      final user = auth.user;
      if (user == null) return atLogin ? null : RoutePaths.login;
      final home = homeFor(user);
      if (home == null) return atLogin ? null : RoutePaths.login;
      if (atSplash || atLogin || path == '/' || path.isEmpty) {
        final from = uri.queryParameters['from'];
        if (from != null && canAccess(user, Uri.parse(from).path)) return from;
        return home;
      }
      if (!canAccess(user, path)) return home;
      return null;
  }
}

String? _deepTarget(Uri uri) {
  final path = uri.path;
  if (path.isEmpty || path == '/' || path == RoutePaths.splash || path == RoutePaths.login) {
    return null;
  }
  return uri.toString();
}

String _withFrom(String target, String? from) =>
    from == null ? target : Uri(path: target, queryParameters: {'from': from}).toString();

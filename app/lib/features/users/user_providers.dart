import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/permissions.dart';
import '../../constants/roles.dart';
import '../../models/role.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repository_providers.dart';

final userDetailProvider = FutureProvider.autoDispose.family<User, int>(
  (ref, id) => ref.watch(userRepositoryProvider).get(id),
);

/// Roles with permissions (`GET /roles`, roles.manage).
final rolesProvider = FutureProvider.autoDispose<List<Role>>(
  (ref) => ref.watch(roleRepositoryProvider).roles(),
);

final permissionsListProvider = FutureProvider.autoDispose<List<PermissionItem>>(
  (ref) => ref.watch(roleRepositoryProvider).permissions(),
);

/// Roles the current user may assign in the user form.
///
/// `GET /roles` requires `roles.manage` (Super Admin). A manager only has
/// `users.manage`, so for them the roles are collected from `GET /users`
/// (technician / delivery users) – see the contract note in the report.
final assignableRolesProvider = FutureProvider.autoDispose<List<Role>>((ref) async {
  final me = ref.watch(currentUserProvider);
  if (me == null) return const [];
  if (me.can(Permissions.rolesManage)) {
    return ref.watch(roleRepositoryProvider).roles();
  }
  final users = await ref.watch(userRepositoryProvider).list(perPage: 100);
  final byId = <int, Role>{};
  for (final u in users.items) {
    final r = u.role;
    if (r != null && (r.name == RoleNames.technician || r.name == RoleNames.delivery)) {
      byId[r.id] = r;
    }
  }
  return byId.values.toList();
});

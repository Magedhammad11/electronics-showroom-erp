/// Base role names (`user.role.name`).
abstract final class RoleNames {
  static const superAdmin = 'super_admin';
  static const manager = 'manager';
  static const technician = 'technician';
  static const delivery = 'delivery';

  static const all = <String>[superAdmin, manager, technician, delivery];
}

/// Which shell (UI) a user lands in.
enum AppArea { manager, technician, delivery }

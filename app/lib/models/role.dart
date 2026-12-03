import '../core/utils/json_utils.dart';

/// Role (`user.role` and `GET /roles` items, the latter with `permissions`).
class Role {
  const Role({
    required this.id,
    required this.name,
    required this.label,
    this.description,
    this.permissions = const [],
    this.usersCount,
  });

  factory Role.fromJson(Json json) => Role(
    id: asInt(json['id']),
    name: asString(json['name']),
    label: asString(json['label'], asString(json['name'])),
    description: asStringOrNull(json['description']),
    permissions: asStringList(json['permissions']),
    usersCount: asIntOrNull(json['users_count']),
  );

  final int id;
  final String name;
  final String label;
  final String? description;
  final List<String> permissions;
  final int? usersCount;

  Json toJson() => {
    'id': id,
    'name': name,
    'label': label,
    if (description != null) 'description': description,
    if (permissions.isNotEmpty) 'permissions': permissions,
  };
}

/// Item of `GET /permissions`. The contract does not define its shape, so
/// both plain strings and `{name, label?, group?}` objects are accepted.
class PermissionItem {
  const PermissionItem({required this.name, this.label, this.group});

  factory PermissionItem.fromAny(Object? raw) {
    if (raw is Map) {
      final json = asMap(raw);
      final name = asString(json['name']);
      return PermissionItem(
        name: name,
        label: asStringOrNull(json['label']),
        group: asStringOrNull(json['group']) ?? _groupOf(name),
      );
    }
    final name = raw?.toString() ?? '';
    return PermissionItem(name: name, group: _groupOf(name));
  }

  final String name;
  final String? label;
  final String? group;

  static String _groupOf(String name) {
    final i = name.indexOf('.');
    return i > 0 ? name.substring(0, i) : name;
  }
}

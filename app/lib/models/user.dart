import '../constants/app_constants.dart';
import '../core/utils/json_utils.dart';
import 'role.dart';

/// docs/API.md §3 User.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.status,
    required this.role,
    required this.permissions,
    this.createdAt,
  });

  factory User.fromJson(Json json) => User(
    id: asInt(json['id']),
    name: asString(json['name']),
    email: asString(json['email']),
    phone: asString(json['phone']),
    status: asString(json['status'], RecordStatus.active),
    role: json['role'] is Map ? Role.fromJson(asMap(json['role'])) : null,
    permissions: asStringList(json['permissions']),
    createdAt: asDate(json['created_at']),
  );

  final int id;
  final String name;
  final String email;
  final String phone;
  final String status;
  final Role? role;
  final List<String> permissions;
  final DateTime? createdAt;

  String get roleName => role?.name ?? '';
  bool get isActive => status == RecordStatus.active;

  bool can(String permission) => permissions.contains(permission);

  bool canAny(Iterable<String> perms) => perms.any(permissions.contains);

  Json toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'status': status,
    'role': role?.toJson(),
    'permissions': permissions,
    'created_at': createdAt?.toIso8601String(),
  };
}

/// Body of `POST /users` and `PUT /users/{id}`.
class UserInput {
  const UserInput({
    required this.name,
    required this.email,
    required this.phone,
    required this.roleId,
    required this.status,
    this.password,
  });

  final String name;
  final String email;
  final String phone;
  final int roleId;
  final String status;
  final String? password;

  Json toJson() => compactJson({
    'name': name,
    'email': email,
    'phone': phone,
    'role_id': roleId,
    'status': status,
    'password': password,
  });
}

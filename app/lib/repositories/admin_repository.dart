import '../core/utils/formatters.dart';
import '../models/app_settings.dart';
import '../models/audit_log.dart';
import '../models/role.dart';
import '../network/api_client.dart';
import '../network/pagination.dart';

/// Roles & permissions (`roles.manage`).
class RoleRepository {
  RoleRepository(this._api);

  final ApiClient _api;

  Future<List<Role>> roles() async {
    final res = await _api.get('/roles');
    return res.dataList.map(Role.fromJson).toList();
  }

  Future<List<PermissionItem>> permissions() async {
    final res = await _api.get('/permissions');
    final data = res.data;
    if (data is List) return data.map(PermissionItem.fromAny).toList();
    return const [];
  }

  Future<Role> create({
    required String name,
    required String label,
    String? description,
    required List<String> permissions,
  }) async {
    final res = await _api.post(
      '/roles',
      data: {
        'name': name,
        'label': label,
        'description': description,
        'permissions': permissions,
      },
    );
    return Role.fromJson(res.dataMap);
  }

  Future<Role> update(
    int id, {
    required String label,
    String? description,
    required List<String> permissions,
  }) async {
    final res = await _api.put(
      '/roles/$id',
      data: {'label': label, 'description': description, 'permissions': permissions},
    );
    return Role.fromJson(res.dataMap);
  }

  Future<void> delete(int id) async {
    await _api.delete('/roles/$id');
  }
}

class SettingsRepository {
  SettingsRepository(this._api);

  final ApiClient _api;

  Future<AppSettings> get() async => AppSettings.fromJson((await _api.get('/settings')).dataMap);

  /// Public: only the showroom name (used on the login screen and headers).
  Future<String> publicStoreName() async =>
      ((await _api.get('/settings/public')).dataMap['store_name'] ?? '').toString();

  Future<AppSettings> update(AppSettings settings) async {
    final res = await _api.put('/settings', data: settings.toJson());
    final data = res.dataMap;
    return data.isEmpty ? settings : AppSettings.fromJson(data);
  }
}

class AuditFilter {
  const AuditFilter({this.entityType, this.entityId, this.userId, this.action, this.from, this.to});

  final String? entityType;
  final int? entityId;
  final int? userId;
  final String? action;
  final DateTime? from;
  final DateTime? to;

  Map<String, Object?> toQuery() => {
    'entity_type': entityType,
    'entity_id': entityId,
    'user_id': userId,
    'action': action,
    'from': from == null ? null : Formatters.apiDate(from!),
    'to': to == null ? null : Formatters.apiDate(to!),
  };
}

class AuditRepository {
  AuditRepository(this._api);

  final ApiClient _api;

  Future<Paginated<AuditLog>> list({
    int page = 1,
    int perPage = 20,
    AuditFilter filter = const AuditFilter(),
  }) async {
    final res = await _api.get(
      '/audit-logs',
      query: listQuery(page: page, perPage: perPage, filters: filter.toQuery()),
    );
    return res.paginated(AuditLog.fromJson);
  }
}

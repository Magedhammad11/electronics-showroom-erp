import '../core/utils/json_utils.dart';
import 'refs.dart';

/// `GET /audit-logs` item and `GET /invoices/{id}/history` item.
///
/// The contract does not define the exact JSON, so parsing is tolerant:
/// `{id, user{id,name}, action, entity_type, entity_id, old_values,
///   new_values, ip_address, created_at}` (aliases: `event`, `auditable_type`,
/// `auditable_id`, `changes`, `description`).
class AuditLog {
  const AuditLog({
    required this.id,
    required this.action,
    this.user,
    this.entityType,
    this.entityId,
    this.oldValues = const {},
    this.newValues = const {},
    this.description,
    this.ipAddress,
    this.createdAt,
  });

  factory AuditLog.fromJson(Json json) {
    final changes = asMap(json['changes']);
    return AuditLog(
      id: asInt(json['id']),
      action: asString(json['action'] ?? json['event']),
      user: PersonRef.maybe(json['user']),
      entityType: asStringOrNull(json['entity_type'] ?? json['auditable_type']),
      entityId: asIntOrNull(json['entity_id'] ?? json['auditable_id']),
      oldValues: asMap(json['old_values'] ?? changes['old']),
      newValues: asMap(json['new_values'] ?? changes['new']),
      description: asStringOrNull(json['description'] ?? json['notes']),
      ipAddress: asStringOrNull(json['ip_address']),
      createdAt: asDate(json['created_at']),
    );
  }

  final int id;
  final String action;
  final PersonRef? user;
  final String? entityType;
  final int? entityId;
  final Json oldValues;
  final Json newValues;
  final String? description;
  final String? ipAddress;
  final DateTime? createdAt;

  /// Short entity label, e.g. `App\Models\Order` → `Order`.
  String get entityLabel {
    final t = entityType ?? '';
    final short = t.contains('\\') ? t.split('\\').last : t;
    return entityId == null ? short : '$short #$entityId';
  }
}

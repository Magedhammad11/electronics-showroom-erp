import '../core/utils/json_utils.dart';

/// docs/API.md §3 Notification.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.relatedId,
    this.readAt,
    this.createdAt,
  });

  factory AppNotification.fromJson(Json json) => AppNotification(
    id: asInt(json['id']),
    title: asString(json['title']),
    body: asString(json['body']),
    type: asString(json['type']),
    relatedId: asIntOrNull(json['related_id']),
    readAt: asDate(json['read_at']),
    createdAt: asDate(json['created_at']),
  );

  final int id;
  final String title;
  final String body;
  final String type;
  final int? relatedId;
  final DateTime? readAt;
  final DateTime? createdAt;

  bool get isRead => readAt != null;

  /// Notifications whose `related_id` is an order id.
  bool get isOrderRelated => type.startsWith('order') && relatedId != null;

  AppNotification markedRead() => AppNotification(
    id: id,
    title: title,
    body: body,
    type: type,
    relatedId: relatedId,
    readAt: readAt ?? DateTime.now().toUtc(),
    createdAt: createdAt,
  );
}

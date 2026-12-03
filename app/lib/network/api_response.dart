import '../core/utils/json_utils.dart';
import 'pagination.dart';

/// Unified success envelope `{success, message, data, meta}`.
class ApiResponse {
  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.meta,
    this.replayed = false,
  });

  factory ApiResponse.fromJson(Object? body, {bool replayed = false}) {
    final map = asMapOrNull(body);
    if (map == null) {
      return ApiResponse(success: true, message: '', data: body, replayed: replayed);
    }
    final hasEnvelope = map.containsKey('success') || map.containsKey('data');
    return ApiResponse(
      success: asBool(map['success'], true),
      message: asString(map['message']),
      data: hasEnvelope ? map['data'] : map,
      meta: map['meta'] is Map ? PaginationMeta.fromJson(asMap(map['meta'])) : null,
      replayed: replayed,
    );
  }

  final bool success;
  final String message;
  final Object? data;
  final PaginationMeta? meta;

  /// `Idempotent-Replayed: true` header was present.
  final bool replayed;

  Json get dataMap => asMap(data);

  List<Json> get dataList => data is List
      ? (data as List).whereType<Map>().map(asMap).toList()
      : const <Json>[];

  Paginated<T> paginated<T>(T Function(Json json) parse) {
    final items = dataList.map(parse).toList();
    return Paginated<T>(
      items: items,
      meta: meta ?? PaginationMeta.single(items.length),
    );
  }
}

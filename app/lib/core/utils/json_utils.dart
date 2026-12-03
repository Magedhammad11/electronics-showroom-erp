/// Tolerant JSON readers: accept num-as-int/double, numeric strings, nulls.
library;

typedef Json = Map<String, dynamic>;

int asInt(Object? v, [int fallback = 0]) => asIntOrNull(v) ?? fallback;

int? asIntOrNull(Object? v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) {
    return int.tryParse(v) ?? double.tryParse(v)?.toInt();
  }
  if (v is bool) return v ? 1 : 0;
  return null;
}

double asDouble(Object? v, [double fallback = 0]) =>
    asDoubleOrNull(v) ?? fallback;

double? asDoubleOrNull(Object? v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

String asString(Object? v, [String fallback = '']) =>
    asStringOrNull(v) ?? fallback;

String? asStringOrNull(Object? v) {
  if (v == null) return null;
  if (v is String) return v;
  return v.toString();
}

bool asBool(Object? v, [bool fallback = false]) {
  if (v == null) return fallback;
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.toLowerCase().trim();
    if (s == 'true' || s == '1' || s == 'yes' || s == 'on') return true;
    if (s == 'false' || s == '0' || s == 'no' || s == 'off') return false;
  }
  return fallback;
}

DateTime? asDate(Object? v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  if (v is String && v.isNotEmpty) return DateTime.tryParse(v);
  return null;
}

Json asMap(Object? v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return v.map((k, val) => MapEntry(k.toString(), val));
  return <String, dynamic>{};
}

Json? asMapOrNull(Object? v) => v is Map ? asMap(v) : null;

List<T> asList<T>(Object? v, T Function(Json json) parse) {
  if (v is! List) return <T>[];
  return v.whereType<Map>().map((e) => parse(asMap(e))).toList();
}

List<String> asStringList(Object? v) {
  if (v is! List) return const <String>[];
  return v
      .map((e) {
        if (e is String) return e;
        if (e is Map) return asString(e['name']);
        return e?.toString() ?? '';
      })
      .where((e) => e.isNotEmpty)
      .toList();
}

/// `{ "pending_approval": 3, ... }` → `Map<String,int>`.
Map<String, int> asIntMap(Object? v) {
  final map = asMap(v);
  return map.map((k, val) => MapEntry(k, asInt(val)));
}

/// Removes null values (useful for request bodies / query parameters).
Json compactJson(Map<String, Object?> source) {
  final out = <String, dynamic>{};
  source.forEach((k, v) {
    if (v == null) return;
    if (v is String && v.trim().isEmpty) return;
    out[k] = v;
  });
  return out;
}

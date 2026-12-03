import 'dart:convert';

/// Deterministic JSON encoding (sorted map keys) used to detect whether a
/// submission payload changed between two attempts.
String canonicalJson(Object? value) => jsonEncode(_canonical(value));

Object? _canonical(Object? value) {
  if (value is Map) {
    final keys = value.keys.map((k) => k.toString()).toList()..sort();
    return {for (final k in keys) k: _canonical(value[k])};
  }
  if (value is Iterable) return value.map(_canonical).toList();
  if (value is num || value is String || value is bool || value == null) {
    return value;
  }
  return value.toString();
}

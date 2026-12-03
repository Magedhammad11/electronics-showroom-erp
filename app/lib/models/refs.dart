import '../core/utils/json_utils.dart';

/// Small `{id, name, phone?}` reference used inside other resources
/// (technician, delivery, approved_by, created_by, user...).
class PersonRef {
  const PersonRef({required this.id, required this.name, this.phone});

  factory PersonRef.fromJson(Json json) => PersonRef(
    id: asInt(json['id']),
    name: asString(json['name']),
    phone: asStringOrNull(json['phone']),
  );

  static PersonRef? maybe(Object? json) =>
      json is Map ? PersonRef.fromJson(asMap(json)) : null;

  final int id;
  final String name;
  final String? phone;

  Json toJson() => {'id': id, 'name': name, if (phone != null) 'phone': phone};
}

/// `{id, name, code?}` reference (product inside transactions, category...).
class NamedRef {
  const NamedRef({required this.id, required this.name, this.code});

  factory NamedRef.fromJson(Json json) => NamedRef(
    id: asInt(json['id']),
    name: asString(json['name']),
    code: asStringOrNull(json['code']),
  );

  static NamedRef? maybe(Object? json) =>
      json is Map ? NamedRef.fromJson(asMap(json)) : null;

  final int id;
  final String name;
  final String? code;

  Json toJson() => {'id': id, 'name': name, if (code != null) 'code': code};
}

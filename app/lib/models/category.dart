import '../constants/app_constants.dart';
import '../core/utils/json_utils.dart';

/// docs/API.md §3 Category.
class Category {
  const Category({
    required this.id,
    required this.name,
    this.imageUrl,
    this.status = RecordStatus.active,
    this.productsCount = 0,
  });

  factory Category.fromJson(Json json) => Category(
    id: asInt(json['id']),
    name: asString(json['name']),
    imageUrl: asStringOrNull(json['image_url']),
    status: asString(json['status'], RecordStatus.active),
    productsCount: asInt(json['products_count']),
  );

  final int id;
  final String name;
  final String? imageUrl;
  final String status;
  final int productsCount;

  bool get isActive => status == RecordStatus.active;

  Json toJson() => {
    'id': id,
    'name': name,
    'image_url': imageUrl,
    'status': status,
    'products_count': productsCount,
  };
}

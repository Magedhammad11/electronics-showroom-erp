import '../constants/app_constants.dart';
import '../core/utils/json_utils.dart';
import 'refs.dart';

/// docs/API.md §3 Product. `purchase_price`, `reserved_quantity` and
/// `sold_quantity` are only present for users with `products.manage`.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.code,
    this.categoryId,
    this.category,
    this.sku,
    this.barcode,
    this.qrCode,
    this.description,
    this.sellingPrice = 0,
    this.purchasePrice,
    this.imageUrl,
    this.minimumStock = 0,
    this.status = RecordStatus.active,
    this.availableQuantity = 0,
    this.reservedQuantity,
    this.soldQuantity,
    this.isLowStock = false,
    this.createdAt,
    this.updatedAt,
  });

  factory Product.fromJson(Json json) => Product(
    id: asInt(json['id']),
    categoryId: asIntOrNull(json['category_id']),
    category: NamedRef.maybe(json['category']),
    name: asString(json['name']),
    code: asString(json['code']),
    sku: asStringOrNull(json['sku']),
    barcode: asStringOrNull(json['barcode']),
    qrCode: asStringOrNull(json['qr_code']),
    description: asStringOrNull(json['description']),
    sellingPrice: asDouble(json['selling_price']),
    purchasePrice: asDoubleOrNull(json['purchase_price']),
    imageUrl: asStringOrNull(json['image_url']),
    minimumStock: asInt(json['minimum_stock']),
    status: asString(json['status'], RecordStatus.active),
    availableQuantity: asInt(json['available_quantity']),
    reservedQuantity: asIntOrNull(json['reserved_quantity']),
    soldQuantity: asIntOrNull(json['sold_quantity']),
    isLowStock: asBool(json['is_low_stock']),
    createdAt: asDate(json['created_at']),
    updatedAt: asDate(json['updated_at']),
  );

  final int id;
  final int? categoryId;
  final NamedRef? category;
  final String name;
  final String code;
  final String? sku;
  final String? barcode;
  final String? qrCode;
  final String? description;
  final double sellingPrice;
  final double? purchasePrice;
  final String? imageUrl;
  final int minimumStock;
  final String status;
  final int availableQuantity;
  final int? reservedQuantity;
  final int? soldQuantity;
  final bool isLowStock;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => status == RecordStatus.active;

  /// Applies an `inventory.updated` realtime payload.
  Product withQuantities({int? available, int? reserved, int? sold}) => Product(
    id: id,
    categoryId: categoryId,
    category: category,
    name: name,
    code: code,
    sku: sku,
    barcode: barcode,
    qrCode: qrCode,
    description: description,
    sellingPrice: sellingPrice,
    purchasePrice: purchasePrice,
    imageUrl: imageUrl,
    minimumStock: minimumStock,
    status: status,
    availableQuantity: available ?? availableQuantity,
    reservedQuantity: reserved ?? reservedQuantity,
    soldQuantity: sold ?? soldQuantity,
    isLowStock: (available ?? availableQuantity) <= minimumStock,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  Json toJson() => {
    'id': id,
    'category_id': categoryId,
    'category': category?.toJson(),
    'name': name,
    'code': code,
    'sku': sku,
    'barcode': barcode,
    'qr_code': qrCode,
    'description': description,
    'selling_price': sellingPrice,
    'purchase_price': purchasePrice,
    'image_url': imageUrl,
    'minimum_stock': minimumStock,
    'status': status,
    'available_quantity': availableQuantity,
    'reserved_quantity': reservedQuantity,
    'sold_quantity': soldQuantity,
    'is_low_stock': isLowStock,
  };
}

/// Body of `POST /products` and `PUT /products/{id}`.
class ProductInput {
  const ProductInput({
    required this.categoryId,
    required this.name,
    required this.code,
    required this.sku,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.minimumStock,
    required this.status,
    this.barcode,
    this.description,
    this.initialQuantity,
  });

  final int categoryId;
  final String name;
  final String code;
  final String sku;
  final String? barcode;
  final String? description;
  final double purchasePrice;
  final double sellingPrice;
  final int minimumStock;
  final String status;

  /// Only sent on create.
  final int? initialQuantity;

  Json toJson() => {
    'category_id': categoryId,
    'name': name,
    'code': code,
    'sku': sku,
    'barcode': (barcode == null || barcode!.trim().isEmpty) ? null : barcode,
    'description': (description == null || description!.trim().isEmpty)
        ? null
        : description,
    'purchase_price': purchasePrice,
    'selling_price': sellingPrice,
    'minimum_stock': minimumStock,
    'status': status,
    if (initialQuantity != null) 'initial_quantity': initialQuantity,
  };
}

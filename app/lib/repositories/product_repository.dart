import '../models/product.dart';
import '../network/api_client.dart';
import '../network/pagination.dart';

class ProductFilter {
  const ProductFilter({
    this.search,
    this.categoryId,
    this.status,
    this.lowStock = false,
    this.sort,
  });

  final String? search;
  final int? categoryId;
  final String? status;
  final bool lowStock;
  final String? sort;

  Map<String, Object?> toQuery() => {
    'category_id': categoryId,
    'status': status,
    'low_stock': lowStock ? 1 : null,
    'sort': sort,
  };
}

class ProductRepository {
  ProductRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Product>> list({
    int page = 1,
    int perPage = 20,
    ProductFilter filter = const ProductFilter(),
  }) async {
    final res = await _api.get(
      '/products',
      query: listQuery(
        page: page,
        perPage: perPage,
        search: filter.search,
        filters: filter.toQuery(),
      ),
    );
    return res.paginated(Product.fromJson);
  }

  /// Exact match by barcode / qr_code / sku / code (scanner).
  Future<Product> lookup(String code) async {
    final res = await _api.get('/products/lookup', query: {'code': code.trim()});
    return Product.fromJson(res.dataMap);
  }

  Future<Product> get(int id) async =>
      Product.fromJson((await _api.get('/products/$id')).dataMap);

  Future<Product> create(ProductInput input) async =>
      Product.fromJson((await _api.post('/products', data: input.toJson())).dataMap);

  Future<Product> update(int id, ProductInput input) async {
    final body = input.toJson()..remove('initial_quantity');
    return Product.fromJson((await _api.put('/products/$id', data: body)).dataMap);
  }

  Future<Product?> uploadImage(int id, UploadFile image) async {
    final res = await _api.multipart('/products/$id/image', files: {'image': image});
    final data = res.dataMap;
    return data.containsKey('id') ? Product.fromJson(data) : null;
  }

  Future<void> delete(int id) async {
    await _api.delete('/products/$id');
  }
}

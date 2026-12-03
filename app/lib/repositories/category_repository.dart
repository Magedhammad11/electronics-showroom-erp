import '../models/category.dart';
import '../network/api_client.dart';
import '../network/pagination.dart';

class CategoryRepository {
  CategoryRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Category>> list({
    int page = 1,
    int perPage = 20,
    String? search,
    String? status,
  }) async {
    final res = await _api.get(
      '/categories',
      query: listQuery(
        page: page,
        perPage: perPage,
        search: search,
        filters: {'status': status},
      ),
    );
    return res.paginated(Category.fromJson);
  }

  /// All categories (max 100) for dropdowns/filters.
  Future<List<Category>> all({String? status}) async =>
      (await list(perPage: 100, status: status)).items;

  Future<Category> get(int id) async =>
      Category.fromJson((await _api.get('/categories/$id')).dataMap);

  Future<Category> create({required String name, required String status}) async {
    final res = await _api.post('/categories', data: {'name': name, 'status': status});
    return Category.fromJson(res.dataMap);
  }

  Future<Category> update(int id, {required String name, required String status}) async {
    final res = await _api.put('/categories/$id', data: {'name': name, 'status': status});
    return Category.fromJson(res.dataMap);
  }

  Future<void> uploadImage(int id, UploadFile image) async {
    await _api.multipart('/categories/$id/image', files: {'image': image});
  }

  Future<void> delete(int id) async {
    await _api.delete('/categories/$id');
  }
}

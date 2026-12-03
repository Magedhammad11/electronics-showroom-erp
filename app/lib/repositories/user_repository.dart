import '../models/user.dart';
import '../network/api_client.dart';
import '../network/pagination.dart';

class UserRepository {
  UserRepository(this._api);

  final ApiClient _api;

  Future<Paginated<User>> list({
    int page = 1,
    int perPage = 20,
    String? search,
    String? role,
    String? status,
  }) async {
    final res = await _api.get(
      '/users',
      query: listQuery(
        page: page,
        perPage: perPage,
        search: search,
        filters: {'role': role, 'status': status},
      ),
    );
    return res.paginated(User.fromJson);
  }

  Future<User> get(int id) async => User.fromJson((await _api.get('/users/$id')).dataMap);

  Future<User> create(UserInput input) async =>
      User.fromJson((await _api.post('/users', data: input.toJson())).dataMap);

  Future<User> update(int id, UserInput input) async =>
      User.fromJson((await _api.put('/users/$id', data: input.toJson())).dataMap);

  /// Soft delete + token revocation.
  Future<void> delete(int id) async {
    await _api.delete('/users/$id');
  }

  /// Active delivery representatives (for assignment).
  Future<List<User>> deliveryReps() async {
    final res = await _api.get('/users/delivery-reps');
    return res.dataList.map(User.fromJson).toList();
  }
}

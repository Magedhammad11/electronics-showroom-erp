import '../core/utils/json_utils.dart';
import '../models/app_notification.dart';
import '../network/api_client.dart';
import '../network/pagination.dart';

class NotificationRepository {
  NotificationRepository(this._api);

  final ApiClient _api;

  Future<Paginated<AppNotification>> list({
    int page = 1,
    int perPage = 20,
    bool unreadOnly = false,
  }) async {
    final res = await _api.get(
      '/notifications',
      query: listQuery(page: page, perPage: perPage, filters: {'unread': unreadOnly ? 1 : null}),
    );
    return res.paginated(AppNotification.fromJson);
  }

  Future<int> unreadCount() async {
    final res = await _api.get('/notifications/unread-count');
    final data = res.data;
    if (data is num) return data.toInt();
    return asInt(res.dataMap['count']);
  }

  Future<void> markRead(int id) async {
    await _api.post('/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _api.post('/notifications/read-all');
  }
}

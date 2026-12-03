import '../core/utils/json_utils.dart';
import '../models/user.dart';
import '../network/api_client.dart';
import '../services/push/firebase_push_notification_service.dart';

class LoginResult {
  const LoginResult({required this.token, required this.user});

  final String token;
  final User user;
}

/// Auth endpoints (docs/API.md §4 Auth).
abstract class AuthRepository implements DeviceTokenRegistrar {
  Future<LoginResult> login({
    required String login,
    required String password,
    required String deviceName,
  });

  Future<User> me();

  Future<void> logout();

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  });
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<LoginResult> login({
    required String login,
    required String password,
    required String deviceName,
  }) async {
    final res = await _api.post(
      '/auth/login',
      data: {'login': login, 'password': password, 'device_name': deviceName},
    );
    final data = res.dataMap;
    return LoginResult(
      token: asString(data['token']),
      user: User.fromJson(asMap(data['user'])),
    );
  }

  @override
  Future<User> me() async {
    final res = await _api.get('/auth/me');
    final data = res.dataMap;
    // Tolerate `{user: {...}}` as well as the plain User.
    return User.fromJson(data['user'] is Map ? asMap(data['user']) : data);
  }

  @override
  Future<void> logout() async {
    await _api.post('/auth/logout');
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _api.put(
      '/auth/password',
      data: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  @override
  Future<void> registerDeviceToken(String token, String platform) async {
    await _api.post('/auth/device-tokens', data: {'token': token, 'platform': platform});
  }

  @override
  Future<void> deleteDeviceToken(String token) async {
    await _api.delete('/auth/device-tokens', data: {'token': token});
  }
}

import 'package:dio/dio.dart';

import '../../core/utils/json_utils.dart';
import '../../network/api_exception.dart';

/// Authorizes private channels against Laravel's broadcasting endpoint
/// (`{API origin}/api/broadcasting/auth`) with the Bearer token.
class BroadcastingAuthorizer {
  BroadcastingAuthorizer({required this.dio, required this.authUrl});

  /// A Dio carrying the auth/locale interceptors.
  final Dio dio;
  final String authUrl;

  Future<String> call(String socketId, String channelName) async {
    try {
      final res = await dio.post<Object?>(
        authUrl,
        data: {'socket_id': socketId, 'channel_name': channelName},
      );
      final body = asMap(res.data);
      // Laravel returns `{auth}`; accept an enveloped `{data:{auth}}` too.
      final auth = asStringOrNull(body['auth']) ??
          asStringOrNull(asMap(body['data'])['auth']);
      if (auth == null || auth.isEmpty) {
        throw const ApiException(code: ApiErrorCode.forbidden, message: 'Missing auth');
      }
      return auth;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

import 'package:dio/dio.dart';

/// Adds `Authorization: Bearer`, `Accept: application/json` and
/// `Accept-Language` to every request.
class ApiHeadersInterceptor extends Interceptor {
  ApiHeadersInterceptor({required this.tokenReader, required this.localeReader});

  final String? Function() tokenReader;
  final String Function() localeReader;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Accept'] = 'application/json';
    options.headers['Accept-Language'] = localeReader();
    final token = tokenReader();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}

/// On HTTP 401 (except the login call itself) clears the session.
class UnauthorizedInterceptor extends Interceptor {
  UnauthorizedInterceptor(this.onUnauthorized);

  final void Function() onUnauthorized;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    final path = err.requestOptions.path;
    if (status == 401 && !path.endsWith('/auth/login')) {
      onUnauthorized();
    }
    handler.next(err);
  }
}

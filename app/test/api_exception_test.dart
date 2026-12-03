import 'dart:convert';
import 'dart:typed_data';

import 'package:almas/network/api_client.dart';
import 'package:almas/network/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Dio adapter returning canned responses and recording requests.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, int status) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

DioException _dio(DioExceptionType type) =>
    DioException(requestOptions: RequestOptions(path: '/x'), type: type);

void main() {
  group('ApiException.fromDio', () {
    test('connection error → NETWORK_ERROR (reuse idempotency key)', () {
      final e = ApiException.fromDio(_dio(DioExceptionType.connectionError));
      expect(e.code, ApiErrorCode.network);
      expect(e.isNetworkError, isTrue);
      expect(e.shouldReuseIdempotencyKey, isTrue);
      expect(e.statusCode, isNull);
    });

    test('timeouts → TIMEOUT', () {
      for (final t in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(ApiException.fromDio(_dio(t)).code, ApiErrorCode.timeout);
      }
    });

    test('cancel → CANCELLED', () {
      expect(ApiException.fromDio(_dio(DioExceptionType.cancel)).code, ApiErrorCode.cancelled);
    });

    test('response with envelope keeps code/message/errors', () {
      final ro = RequestOptions(path: '/orders');
      final e = ApiException.fromDio(
        DioException(
          requestOptions: ro,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: ro,
            statusCode: 422,
            data: {
              'success': false,
              'message': 'بيانات غير صالحة',
              'code': 'VALIDATION_ERROR',
              'errors': {
                'customer_phone': ['الهاتف مطلوب'],
              },
            },
          ),
        ),
      );
      expect(e.isValidation, isTrue);
      expect(e.statusCode, 422);
      expect(e.message, 'بيانات غير صالحة');
      expect(e.fieldError('customer_phone'), 'الهاتف مطلوب');
      expect(e.shouldReuseIdempotencyKey, isFalse);
    });

    test('non-JSON body falls back to status code mapping', () {
      expect(ApiException.fromResponse(500, '<html>').code, ApiErrorCode.serverError);
      expect(ApiException.fromResponse(500, '<html>').shouldReuseIdempotencyKey, isTrue);
      expect(ApiException.fromResponse(401, null).isUnauthenticated, isTrue);
      expect(ApiException.fromResponse(403, null).code, ApiErrorCode.forbidden);
      expect(ApiException.fromResponse(404, null).code, ApiErrorCode.notFound);
      expect(ApiException.fromResponse(428, null).code, ApiErrorCode.idempotencyKeyRequired);
      expect(ApiException.fromResponse(429, null).code, ApiErrorCode.tooManyRequests);
    });

    test('IDEMPOTENCY_IN_PROGRESS keeps the key', () {
      final e = ApiException.fromResponse(409, {'success': false, 'message': '', 'code': 'IDEMPOTENCY_IN_PROGRESS'});
      expect(e.shouldReuseIdempotencyKey, isTrue);
    });
  });

  group('ApiClient', () {
    test('sends Idempotency-Key and unwraps the envelope', () async {
      final adapter = _FakeAdapter(
        (o) => _json({
          'success': true,
          'message': 'OK',
          'data': {'id': 1},
        }, 201),
      );
      final client = ApiClient(Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter);
      final res = await client.post('/pos/checkout', data: {'a': 1}, idempotencyKey: 'key-123');
      expect(res.success, isTrue);
      expect(res.dataMap['id'], 1);
      expect(adapter.requests.single.headers['Idempotency-Key'], 'key-123');
    });

    test('maps HTTP errors to ApiException', () async {
      final adapter = _FakeAdapter(
        (o) => _json({
          'success': false,
          'message': 'انتقال غير مسموح',
          'code': 'INVALID_TRANSITION',
          'errors': <String, dynamic>{},
        }, 409),
      );
      final client = ApiClient(Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter);
      await expectLater(
        client.post('/orders/1/approve'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.invalidTransition)),
      );
    });
  });
}

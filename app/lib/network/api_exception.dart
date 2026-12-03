import 'package:dio/dio.dart';

import '../core/utils/json_utils.dart';

/// Error codes from docs/API.md §1 plus client-side codes.
abstract final class ApiErrorCode {
  static const unauthenticated = 'UNAUTHENTICATED';
  static const forbidden = 'FORBIDDEN';
  static const accountInactive = 'ACCOUNT_INACTIVE';
  static const notFound = 'NOT_FOUND';
  static const invalidTransition = 'INVALID_TRANSITION';
  static const insufficientStock = 'INSUFFICIENT_STOCK';
  static const idempotencyInProgress = 'IDEMPOTENCY_IN_PROGRESS';
  static const validation = 'VALIDATION_ERROR';
  static const idempotencyKeyReused = 'IDEMPOTENCY_KEY_REUSED';
  static const idempotencyKeyRequired = 'IDEMPOTENCY_KEY_REQUIRED';
  static const tooManyRequests = 'TOO_MANY_REQUESTS';
  static const serverError = 'SERVER_ERROR';
  static const categoryHasProducts = 'CATEGORY_HAS_PRODUCTS';
  static const productHasReservations = 'PRODUCT_HAS_RESERVATIONS';

  // Client side.
  static const network = 'NETWORK_ERROR';
  static const timeout = 'TIMEOUT';
  static const cancelled = 'CANCELLED';
  static const unknown = 'UNKNOWN';
}

/// Every failed API call is mapped to this exception.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.errors = const {},
    this.statusCode,
  });

  /// Builds from an HTTP status + decoded body
  /// (`{success:false,message,code,errors}`), tolerating non-JSON bodies.
  factory ApiException.fromResponse(int? statusCode, Object? body) {
    final map = asMapOrNull(body);
    final code = asStringOrNull(map?['code']) ?? _codeForStatus(statusCode);
    final message = asStringOrNull(map?['message']) ?? '';
    return ApiException(
      code: code,
      message: message,
      errors: _parseErrors(map?['errors']),
      statusCode: statusCode,
    );
  }

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response != null) {
      return ApiException.fromResponse(response.statusCode, response.data);
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(code: ApiErrorCode.timeout, message: '');
      case DioExceptionType.cancel:
        return const ApiException(code: ApiErrorCode.cancelled, message: '');
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
      case DioExceptionType.badCertificate:
        return const ApiException(code: ApiErrorCode.network, message: '');
      case DioExceptionType.badResponse:
        return const ApiException(code: ApiErrorCode.unknown, message: '');
    }
  }

  final String code;

  /// Server message (already localized by `Accept-Language`). May be empty
  /// for client-side errors; the UI then shows a localized fallback.
  final String message;

  /// Field → messages (`items.0.quantity` → [...]).
  final Map<String, List<String>> errors;
  final int? statusCode;

  bool get isNetworkError =>
      code == ApiErrorCode.network || code == ApiErrorCode.timeout;

  bool get isUnauthenticated =>
      statusCode == 401 || code == ApiErrorCode.unauthenticated;

  bool get isValidation => code == ApiErrorCode.validation;

  bool get isInsufficientStock => code == ApiErrorCode.insufficientStock;

  /// True when retrying the very same submission must reuse the same
  /// Idempotency-Key (request may or may not have reached the server).
  bool get shouldReuseIdempotencyKey =>
      isNetworkError ||
      code == ApiErrorCode.idempotencyInProgress ||
      (statusCode != null && statusCode! >= 500);

  String? fieldError(String field) {
    final list = errors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  /// All error messages flattened (used for INSUFFICIENT_STOCK details).
  List<String> get allErrorMessages =>
      errors.values.expand((e) => e).where((e) => e.isNotEmpty).toList();

  static Map<String, List<String>> _parseErrors(Object? raw) {
    if (raw is Map) {
      final out = <String, List<String>>{};
      raw.forEach((k, v) {
        if (v is List) {
          out[k.toString()] = v.map((e) => e.toString()).toList();
        } else if (v is Map) {
          out[k.toString()] = v.values.map((e) => e.toString()).toList();
        } else if (v != null) {
          out[k.toString()] = [v.toString()];
        }
      });
      return out;
    }
    if (raw is List) {
      return {
        for (var i = 0; i < raw.length; i++) '$i': [raw[i].toString()],
      };
    }
    return const {};
  }

  static String _codeForStatus(int? status) {
    switch (status) {
      case 401:
        return ApiErrorCode.unauthenticated;
      case 403:
        return ApiErrorCode.forbidden;
      case 404:
        return ApiErrorCode.notFound;
      case 422:
        return ApiErrorCode.validation;
      case 428:
        return ApiErrorCode.idempotencyKeyRequired;
      case 429:
        return ApiErrorCode.tooManyRequests;
    }
    if (status != null && status >= 500) return ApiErrorCode.serverError;
    return ApiErrorCode.unknown;
  }

  @override
  String toString() => 'ApiException($statusCode $code: $message)';
}

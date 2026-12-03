import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/utils/json_utils.dart';
import 'api_exception.dart';
import 'api_response.dart';

/// A file to upload in a multipart request (bytes work on web + mobile).
class UploadFile {
  const UploadFile({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;
}

/// A binary download (CSV export...).
class DownloadedFile {
  const DownloadedFile({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

/// Thin wrapper over Dio returning [ApiResponse] or throwing [ApiException].
class ApiClient {
  ApiClient(this.dio);

  final Dio dio;

  static const idempotencyHeader = 'Idempotency-Key';

  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get<Object?>(path, queryParameters: _clean(query)));

  Future<ApiResponse> post(
    String path, {
    Object? data,
    String? idempotencyKey,
    Map<String, dynamic>? query,
  }) => _send(
    () => dio.post<Object?>(
      path,
      data: data ?? const <String, dynamic>{},
      queryParameters: _clean(query),
      options: _options(idempotencyKey),
    ),
  );

  Future<ApiResponse> put(String path, {Object? data}) =>
      _send(() => dio.put<Object?>(path, data: data ?? const <String, dynamic>{}));

  Future<ApiResponse> delete(String path, {Object? data}) =>
      _send(() => dio.delete<Object?>(path, data: data));

  Future<ApiResponse> multipart(
    String path, {
    Map<String, Object?> fields = const {},
    Map<String, UploadFile> files = const {},
    String? idempotencyKey,
  }) {
    return _send(() {
      final form = FormData();
      fields.forEach((k, v) {
        if (v == null) return;
        form.fields.add(MapEntry(k, v is bool ? (v ? '1' : '0') : v.toString()));
      });
      files.forEach((k, f) {
        form.files.add(
          MapEntry(k, MultipartFile.fromBytes(f.bytes, filename: f.filename)),
        );
      });
      return dio.post<Object?>(path, data: form, options: _options(idempotencyKey));
    });
  }

  Future<DownloadedFile> download(
    String path, {
    Map<String, dynamic>? query,
    required String fallbackName,
  }) async {
    try {
      final res = await dio.get<List<int>>(
        path,
        queryParameters: _clean(query),
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': 'text/csv, application/json'},
        ),
      );
      final disposition = res.headers.value('content-disposition');
      final type = res.headers.value('content-type') ?? 'text/csv';
      return DownloadedFile(
        bytes: Uint8List.fromList(res.data ?? const <int>[]),
        filename: _filenameFrom(disposition) ?? fallbackName,
        mimeType: type.split(';').first.trim(),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ApiResponse> _send(Future<Response<Object?>> Function() call) async {
    try {
      final res = await call();
      final replayed = res.headers.value('idempotent-replayed') == 'true';
      final body = res.data;
      final map = asMapOrNull(body);
      if (map != null && map['success'] == false) {
        throw ApiException.fromResponse(res.statusCode, map);
      }
      return ApiResponse.fromJson(body, replayed: replayed);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Options? _options(String? idempotencyKey) => idempotencyKey == null
      ? null
      : Options(headers: {idempotencyHeader: idempotencyKey});

  Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    return compactJson(query);
  }

  static String? _filenameFrom(String? disposition) {
    if (disposition == null) return null;
    final utf = RegExp(r"filename\*=UTF-8''([^;]+)").firstMatch(disposition);
    if (utf != null) return Uri.decodeComponent(utf.group(1)!);
    final plain = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
    return plain?.group(1);
  }
}

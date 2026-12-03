import '../models/invoice.dart';
import '../network/api_client.dart';

class PosRepository {
  PosRepository(this._api);

  final ApiClient _api;

  /// Idempotency-Key is REQUIRED. Returns the created [Invoice] (201).
  Future<Invoice> checkout(PosCheckoutInput input, {required String idempotencyKey}) async {
    final res = await _api.post(
      '/pos/checkout',
      data: input.toJson(),
      idempotencyKey: idempotencyKey,
    );
    return Invoice.fromJson(res.dataMap);
  }
}

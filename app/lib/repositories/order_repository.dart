import '../core/utils/formatters.dart';
import '../core/utils/json_utils.dart';
import '../models/invoice.dart';
import '../models/order.dart';
import '../network/api_client.dart';
import '../network/api_response.dart';
import '../network/pagination.dart';

class OrderFilter {
  const OrderFilter({
    this.statuses = const [],
    this.search,
    this.technicianId,
    this.deliveryId,
    this.from,
    this.to,
  });

  final List<String> statuses;
  final String? search;
  final int? technicianId;
  final int? deliveryId;
  final DateTime? from;
  final DateTime? to;

  Map<String, Object?> toQuery() => {
    'status': statuses.isEmpty ? null : statuses.join(','),
    'technician_id': technicianId,
    'delivery_id': deliveryId,
    'from': from == null ? null : Formatters.apiDate(from!),
    'to': to == null ? null : Formatters.apiDate(to!),
  };
}

/// Orders + workflow actions (docs/API.md §4 Orders).
class OrderRepository {
  OrderRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Order>> list({
    int page = 1,
    int perPage = 20,
    OrderFilter filter = const OrderFilter(),
  }) async {
    final res = await _api.get(
      '/orders',
      query: listQuery(
        page: page,
        perPage: perPage,
        search: filter.search,
        filters: filter.toQuery(),
      ),
    );
    return res.paginated(Order.fromJson);
  }

  Future<Order> get(int id) async => Order.fromJson((await _api.get('/orders/$id')).dataMap);

  /// Idempotency-Key is REQUIRED.
  Future<Order> create(CreateOrderInput input, {required String idempotencyKey}) async {
    final res = await _api.post('/orders', data: input.toJson(), idempotencyKey: idempotencyKey);
    return Order.fromJson(res.dataMap);
  }

  Future<Order?> approve(int id, {String? idempotencyKey}) =>
      _action('/orders/$id/approve', idempotencyKey: idempotencyKey);

  Future<Order?> reject(int id, {required String reason, String? idempotencyKey}) =>
      _action('/orders/$id/reject', data: {'reason': reason}, idempotencyKey: idempotencyKey);

  Future<Order?> prepare(int id) => _action('/orders/$id/prepare');

  Future<Order?> ready(int id) => _action('/orders/$id/ready');

  Future<Order?> assignDelivery(int id, {required int deliveryId, String? idempotencyKey}) =>
      _action(
        '/orders/$id/assign-delivery',
        data: {'delivery_id': deliveryId},
        idempotencyKey: idempotencyKey,
      );

  /// `status`: received | out_for_delivery | arrived (in order only).
  Future<Order?> deliveryStatus(
    int id, {
    required String status,
    String? notes,
    String? idempotencyKey,
  }) => _action(
    '/orders/$id/delivery-status',
    data: compactJson({'status': status, 'notes': notes}),
    idempotencyKey: idempotencyKey,
  );

  /// multipart: recipient_name?, notes?, proof_image?, signature_image?
  Future<Order?> confirmDelivery(
    int id, {
    String? recipientName,
    String? notes,
    UploadFile? proofImage,
    UploadFile? signatureImage,
    String? idempotencyKey,
  }) async {
    final res = await _api.multipart(
      '/orders/$id/confirm-delivery',
      fields: compactJson({'recipient_name': recipientName, 'notes': notes}),
      files: {
        'proof_image': ?proofImage,
        'signature_image': ?signatureImage,
      },
      idempotencyKey: idempotencyKey,
    );
    return _orderOrNull(res);
  }

  Future<Order?> cancel(int id, {required String reason, String? idempotencyKey}) =>
      _action('/orders/$id/cancel', data: {'reason': reason}, idempotencyKey: idempotencyKey);

  /// Creates the invoice of a delivered order; returns the [Invoice].
  Future<Invoice> createInvoice(
    int id, {
    required String paymentMethod,
    String? idempotencyKey,
  }) async {
    final res = await _api.post(
      '/orders/$id/invoice',
      data: {'payment_method': paymentMethod},
      idempotencyKey: idempotencyKey,
    );
    return Invoice.fromJson(res.dataMap);
  }

  Future<Order?> _action(String path, {Object? data, String? idempotencyKey}) async {
    final res = await _api.post(path, data: data, idempotencyKey: idempotencyKey);
    return _orderOrNull(res);
  }

  Order? _orderOrNull(ApiResponse res) {
    final data = res.dataMap;
    return data.containsKey('order_number') ? Order.fromJson(data) : null;
  }
}

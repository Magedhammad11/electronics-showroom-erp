import '../core/utils/formatters.dart';
import '../models/inventory_transaction.dart';
import '../network/api_client.dart';
import '../network/pagination.dart';

class TransactionFilter {
  const TransactionFilter({
    this.productId,
    this.type,
    this.orderId,
    this.invoiceId,
    this.userId,
    this.from,
    this.to,
  });

  final int? productId;
  final String? type;
  final int? orderId;
  final int? invoiceId;
  final int? userId;
  final DateTime? from;
  final DateTime? to;

  Map<String, Object?> toQuery() => {
    'product_id': productId,
    'type': type,
    'order_id': orderId,
    'invoice_id': invoiceId,
    'user_id': userId,
    'from': from == null ? null : Formatters.apiDate(from!),
    'to': to == null ? null : Formatters.apiDate(to!),
  };
}

class InventoryRepository {
  InventoryRepository(this._api);

  final ApiClient _api;

  Future<Paginated<InventoryTransaction>> transactions({
    int page = 1,
    int perPage = 20,
    TransactionFilter filter = const TransactionFilter(),
  }) async {
    final res = await _api.get(
      '/inventory/transactions',
      query: listQuery(page: page, perPage: perPage, filters: filter.toQuery()),
    );
    return res.paginated(InventoryTransaction.fromJson);
  }

  Future<void> stockIn(
    int productId, {
    required int quantity,
    String? notes,
    String? idempotencyKey,
  }) async {
    await _api.post(
      '/inventory/$productId/stock-in',
      data: {
        'quantity': quantity,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
      idempotencyKey: idempotencyKey,
    );
  }

  Future<void> adjust(
    int productId, {
    required int availableQuantity,
    required String reason,
    String? idempotencyKey,
  }) async {
    await _api.post(
      '/inventory/$productId/adjust',
      data: {'available_quantity': availableQuantity, 'reason': reason.trim()},
      idempotencyKey: idempotencyKey,
    );
  }
}

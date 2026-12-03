import '../core/utils/formatters.dart';
import '../models/audit_log.dart';
import '../models/invoice.dart';
import '../network/api_client.dart';
import '../network/pagination.dart';

class InvoiceFilter {
  const InvoiceFilter({
    this.search,
    this.paymentMethod,
    this.status,
    this.source,
    this.from,
    this.to,
  });

  final String? search;
  final String? paymentMethod;
  final String? status;
  final String? source;
  final DateTime? from;
  final DateTime? to;

  Map<String, Object?> toQuery() => {
    'payment_method': paymentMethod,
    'status': status,
    'source': source,
    'from': from == null ? null : Formatters.apiDate(from!),
    'to': to == null ? null : Formatters.apiDate(to!),
  };
}

class InvoiceRepository {
  InvoiceRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Invoice>> list({
    int page = 1,
    int perPage = 20,
    InvoiceFilter filter = const InvoiceFilter(),
  }) async {
    final res = await _api.get(
      '/invoices',
      query: listQuery(
        page: page,
        perPage: perPage,
        search: filter.search,
        filters: filter.toQuery(),
      ),
    );
    return res.paginated(Invoice.fromJson);
  }

  Future<Invoice> get(int id) async => Invoice.fromJson((await _api.get('/invoices/$id')).dataMap);

  /// Increments `print_count` (call after a successful print).
  Future<void> markPrinted(int id) async {
    await _api.post('/invoices/$id/printed');
  }

  Future<Invoice?> cancel(int id, {required String reason, String? idempotencyKey}) async {
    final res = await _api.post(
      '/invoices/$id/cancel',
      data: {'reason': reason},
      idempotencyKey: idempotencyKey,
    );
    final data = res.dataMap;
    return data.containsKey('invoice_number') ? Invoice.fromJson(data) : null;
  }

  Future<List<AuditLog>> history(int id) async {
    final res = await _api.get('/invoices/$id/history');
    return res.dataList.map(AuditLog.fromJson).toList();
  }
}

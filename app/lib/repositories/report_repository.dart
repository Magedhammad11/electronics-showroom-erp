import '../core/utils/formatters.dart';
import '../core/utils/json_utils.dart';
import '../models/product.dart';
import '../models/reports.dart';
import '../network/api_client.dart';

/// Reports (`reports.view`), all accepting `from`/`to` (YYYY-MM-DD).
class ReportRepository {
  ReportRepository(this._api);

  final ApiClient _api;

  Map<String, dynamic> _range(ReportRange r, [Map<String, Object?> extra = const {}]) =>
      compactJson({'from': Formatters.apiDate(r.from), 'to': Formatters.apiDate(r.to), ...extra});

  Future<ReportSummary> summary(ReportRange range) async =>
      ReportSummary.fromJson((await _api.get('/reports/summary', query: _range(range))).dataMap);

  /// [groupBy]: `day` | `month`.
  Future<List<SalesPoint>> sales(ReportRange range, {String groupBy = 'day'}) async {
    final res = await _api.get('/reports/sales', query: _range(range, {'group_by': groupBy}));
    return res.dataList.map(SalesPoint.fromJson).toList();
  }

  Future<List<BestSellingItem>> bestSelling(ReportRange range, {int limit = 10}) async {
    final res = await _api.get('/reports/best-selling', query: _range(range, {'limit': limit}));
    return res.dataList.map(BestSellingItem.fromJson).toList();
  }

  Future<List<Product>> lowStock(ReportRange range) async {
    final res = await _api.get('/reports/low-stock', query: _range(range));
    return res.dataList.map(Product.fromJson).toList();
  }

  Future<List<InventoryMovementItem>> inventoryMovement(ReportRange range, {int? productId}) async {
    final res = await _api.get(
      '/reports/inventory-movement',
      query: _range(range, {'product_id': productId}),
    );
    return res.dataList.map(InventoryMovementItem.fromJson).toList();
  }

  Future<List<TechnicianPerformance>> technicians(ReportRange range) async {
    final res = await _api.get('/reports/technicians', query: _range(range));
    return res.dataList.map(TechnicianPerformance.fromJson).toList();
  }

  Future<List<DeliveryPerformance>> delivery(ReportRange range) async {
    final res = await _api.get('/reports/delivery', query: _range(range));
    return res.dataList.map(DeliveryPerformance.fromJson).toList();
  }

  /// `GET /reports/{type}/export` → CSV (UTF-8 BOM).
  Future<DownloadedFile> export(
    String type,
    ReportRange range, {
    Map<String, Object?> extra = const {},
  }) {
    final from = Formatters.apiDate(range.from);
    final to = Formatters.apiDate(range.to);
    return _api.download(
      '/reports/$type/export',
      query: _range(range, extra),
      fallbackName: 'almas-$type-$from-$to.csv',
    );
  }
}

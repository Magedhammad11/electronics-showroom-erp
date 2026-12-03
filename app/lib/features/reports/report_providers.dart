import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/product.dart';
import '../../models/reports.dart';
import '../../providers/repository_providers.dart';

final reportSummaryProvider = FutureProvider.autoDispose.family<ReportSummary, ReportRange>(
  (ref, range) => ref.watch(reportRepositoryProvider).summary(range),
);

/// Key: (range, group_by).
final salesReportProvider = FutureProvider.autoDispose.family<List<SalesPoint>, (ReportRange, String)>(
  (ref, key) => ref.watch(reportRepositoryProvider).sales(key.$1, groupBy: key.$2),
);

final bestSellingProvider = FutureProvider.autoDispose.family<List<BestSellingItem>, ReportRange>(
  (ref, range) => ref.watch(reportRepositoryProvider).bestSelling(range, limit: 20),
);

final lowStockReportProvider = FutureProvider.autoDispose.family<List<Product>, ReportRange>(
  (ref, range) => ref.watch(reportRepositoryProvider).lowStock(range),
);

/// Key: (range, product_id?).
final inventoryMovementProvider =
    FutureProvider.autoDispose.family<List<InventoryMovementItem>, (ReportRange, int?)>(
      (ref, key) => ref.watch(reportRepositoryProvider).inventoryMovement(key.$1, productId: key.$2),
    );

final technicianReportProvider = FutureProvider.autoDispose.family<List<TechnicianPerformance>, ReportRange>(
  (ref, range) => ref.watch(reportRepositoryProvider).technicians(range),
);

final deliveryReportProvider = FutureProvider.autoDispose.family<List<DeliveryPerformance>, ReportRange>(
  (ref, range) => ref.watch(reportRepositoryProvider).delivery(range),
);

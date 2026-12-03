import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/audit_log.dart';
import '../../models/invoice.dart';
import '../../providers/repository_providers.dart';

final invoiceDetailProvider = FutureProvider.autoDispose.family<Invoice, int>(
  (ref, id) => ref.watch(invoiceRepositoryProvider).get(id),
);

final invoiceHistoryProvider = FutureProvider.autoDispose.family<List<AuditLog>, int>(
  (ref, id) => ref.watch(invoiceRepositoryProvider).history(id),
);

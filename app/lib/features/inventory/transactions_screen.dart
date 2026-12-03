import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/inventory_transaction.dart';
import '../../models/product.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/inventory_repository.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../../shared/widgets/product_picker_dialog.dart';

/// Inventory transactions log with filters (type, product, date range).
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String? _type;
  Product? _product;
  DateTimeRange? _range;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final repo = ref.read(inventoryRepositoryProvider);
    return AppPage(
      title: l.transactions,
      body: Column(
        children: [
          FilterBar(
            children: [
              FilterDropdown<String>(
                label: l.type,
                value: _type,
                items: {for (final t in InventoryTxType.all) t: l.txTypeLabel(t)},
                onChanged: (v) => setState(() => _type = v),
              ),
              InputChip(
                avatar: const Icon(Icons.inventory_2_outlined, size: 18),
                label: Text(_product?.name ?? l.allProducts),
                onPressed: () async {
                  final p = await pickProduct(context);
                  if (p != null) setState(() => _product = p);
                },
                onDeleted: _product == null ? null : () => setState(() => _product = null),
              ),
              DateRangeButton(range: _range, onChanged: (r) => setState(() => _range = r)),
            ],
          ),
          Expanded(
            child: PagedListView<InventoryTransaction>(
              filterKey: Object.hash(_type, _product?.id, _range),
              emptyMessage: l.noTransactions,
              fetch: (page) => repo.transactions(
                page: page,
                filter: TransactionFilter(
                  type: _type,
                  productId: _product?.id,
                  from: _range?.start,
                  to: _range?.end,
                ),
              ),
              itemBuilder: (context, tx) => ContentWidth(maxWidth: 1000, child: _TransactionCard(tx: tx)),
            ),
          ),
        ],
      ),
    );
  }
}

Color _typeColor(String type) => switch (type) {
  InventoryTxType.stockIn => AppColors.success,
  InventoryTxType.adjustment => AppColors.warning,
  InventoryTxType.reserve => const Color(0xFF7E57C2),
  InventoryTxType.release => AppColors.iceBlue,
  InventoryTxType.deliver => const Color(0xFF00897B),
  InventoryTxType.sale => AppColors.gold,
  InventoryTxType.saleReversal => AppColors.danger,
  _ => AppColors.navyLight,
};

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.tx});

  final InventoryTransaction tx;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline);
    Widget delta(String label, int before, int after) => Text(
      '$label: $before → $after',
      style: theme.textTheme.bodySmall?.copyWith(
        fontWeight: before == after ? FontWeight.w400 : FontWeight.w800,
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Pill(label: l.txTypeLabel(tx.type), color: _typeColor(tx.type)),
                const SizedBox(width: 8),
                Text('× ${tx.quantity}', style: const TextStyle(fontWeight: FontWeight.w800)),
                const Spacer(),
                Text(f.dateTime(tx.createdAt), style: muted),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              [tx.product?.name ?? '', if (tx.product?.code != null) tx.product!.code!].join(' · '),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                delta(l.available, tx.availableBefore, tx.availableAfter),
                delta(l.reserved, tx.reservedBefore, tx.reservedAfter),
                delta(l.sold, tx.soldBefore, tx.soldAfter),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (tx.user != null) l.byUser(tx.user!.name),
                if (tx.orderNumber != null) '${l.order}: ${tx.orderNumber}',
                if (tx.invoiceNumber != null) '${l.invoice}: ${tx.invoiceNumber}',
                if (tx.notes != null && tx.notes!.isNotEmpty) tx.notes!,
              ].join(' · '),
              style: muted,
            ),
          ],
        ),
      ),
    );
  }
}

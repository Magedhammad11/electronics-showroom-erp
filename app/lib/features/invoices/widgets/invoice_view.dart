import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/invoice.dart';
import '../../../shared/widgets/brand_logo.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/status_chip.dart';

/// On-screen invoice (same content as the PDF).
class InvoiceView extends StatelessWidget {
  const InvoiceView({super.key, required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final store = invoice.store;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline);

    Widget totalRow(String k, String v, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(k, style: strong ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium),
          const Spacer(),
          Text(
            v,
            style: (strong ? theme.textTheme.titleLarge : theme.textTheme.bodyMedium)?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 12,
              spacing: 12,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandMark(size: 48),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store?.name.isNotEmpty == true ? store!.name : l.appTitle,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        if (store?.phone != null) Text(store!.phone!, style: muted),
                        if (store?.address != null) Text(store!.address!, style: muted),
                        if (store?.taxNumber != null) Text('${l.taxNumber}: ${store!.taxNumber}', style: muted),
                      ],
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l.invoice,
                      style: theme.textTheme.titleLarge?.copyWith(color: AppColors.gold, fontWeight: FontWeight.w800),
                    ),
                    SelectableText(invoice.invoiceNumber, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(f.dateTime(invoice.createdAt), style: muted),
                    const SizedBox(height: 4),
                    InvoiceStatusChip(status: invoice.status),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(height: 2, color: AppColors.gold),
            const SizedBox(height: 12),
            if (invoice.isCancelled && invoice.cancelReason != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${l.cancelReason}: ${invoice.cancelReason}'
                  '${invoice.cancelledBy == null ? '' : ' · ${l.byUser(invoice.cancelledBy!.name)}'}',
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            InfoRow(label: l.customerName, value: invoice.customerName ?? l.walkInCustomer),
            if (invoice.customerPhone != null) InfoRow(label: l.phone, value: invoice.customerPhone!),
            InfoRow(label: l.paymentMethod, value: l.paymentLabel(invoice.paymentMethod)),
            InfoRow(label: l.source, value: l.invoiceSourceLabel(invoice.source)),
            if (invoice.orderNumber != null) InfoRow(label: l.order, value: invoice.orderNumber!),
            if (invoice.createdBy != null) InfoRow(label: l.cashier, value: invoice.createdBy!.name),
            InfoRow(label: l.printCountLabel, value: '${invoice.printCount}'),
            const SizedBox(height: 12),
            for (final item in invoice.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${item.productCode} · ${item.quantity} × ${f.money(item.unitPrice)}', style: muted),
                        ],
                      ),
                    ),
                    Text(f.money(item.totalPrice), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            const Divider(height: 24),
            totalRow(l.subtotal, f.money(invoice.subtotal)),
            if (invoice.discount > 0) totalRow(l.discount, '- ${f.money(invoice.discount)}'),
            totalRow(l.total, f.money(invoice.total), strong: true),
            if (invoice.notes != null && invoice.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('${l.notes}: ${invoice.notes}', style: muted),
            ],
          ],
        ),
      ),
    );
  }
}

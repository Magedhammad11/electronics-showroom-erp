import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_colors.dart';
import '../../../constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/product.dart';
import '../../../models/reports.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/product_picker_dialog.dart';
import '../../../shared/widgets/state_views.dart';
import '../report_providers.dart';
import 'report_widgets.dart';

/// Scrollable tab body with a header row (title + CSV button).
class _TabBody extends StatelessWidget {
  const _TabBody({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    ],
  );
}

class SummaryTab extends ConsumerStatefulWidget {
  const SummaryTab({super.key, required this.range});

  final ReportRange range;

  @override
  ConsumerState<SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends ConsumerState<SummaryTab> {
  String _groupBy = 'day';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final summary = ref.watch(reportSummaryProvider(widget.range));
    final sales = ref.watch(salesReportProvider((widget.range, _groupBy)));
    return _TabBody(
      children: [
        AsyncValueView<ReportSummary>(
          value: summary,
          onRetry: () => ref.invalidate(reportSummaryProvider(widget.range)),
          data: (s) => KpiGrid(
            children: [
              KpiCard(label: l.salesTotal, value: f.money(s.salesTotal), icon: Icons.payments_outlined, color: AppColors.gold),
              KpiCard(label: l.paymentCash, value: f.money(s.cashTotal), icon: Icons.money, color: AppColors.success),
              KpiCard(label: l.paymentInstapay, value: f.money(s.instapayTotal), icon: Icons.phone_iphone, color: AppColors.iceBlue),
              KpiCard(label: l.invoicesCount, value: f.number(s.invoicesCount), icon: Icons.receipt_outlined),
              KpiCard(label: l.discountTotal, value: f.money(s.discountTotal), icon: Icons.discount_outlined, color: AppColors.warning),
              KpiCard(label: l.ordersTotal, value: f.number(s.ordersTotal), icon: Icons.receipt_long_outlined),
              KpiCard(label: l.statusDelivered, value: f.number(s.ordersDelivered), icon: Icons.task_alt, color: AppColors.success),
              KpiCard(label: l.statusCancelled, value: f.number(s.ordersCancelled), icon: Icons.cancel_outlined, color: const Color(0xFF8D6E63)),
              KpiCard(label: l.statusRejected, value: f.number(s.ordersRejected), icon: Icons.block, color: AppColors.danger),
              KpiCard(label: l.deliveredOrdersValue, value: f.money(s.deliveredOrdersValue), icon: Icons.local_shipping_outlined, color: AppColors.gold),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: l.salesChart,
          icon: Icons.bar_chart,
          trailing: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'day', label: Text(l.byDay)),
                  ButtonSegment(value: 'month', label: Text(l.byMonth)),
                ],
                selected: {_groupBy},
                onSelectionChanged: (s) => setState(() => _groupBy = s.first),
              ),
              CsvExportButton(type: ReportType.sales, range: widget.range, extra: {'group_by': _groupBy}),
            ],
          ),
          child: AsyncValueView<List<SalesPoint>>(
            value: sales,
            onRetry: () => ref.invalidate(salesReportProvider((widget.range, _groupBy))),
            data: (points) => points.isEmpty
                ? EmptyView(message: l.noData)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SalesBarChart(points: points),
                      const SizedBox(height: 12),
                      ReportTable(
                        columns: [l.period, l.invoicesCount, l.paymentCash, l.paymentInstapay, l.total],
                        rows: [
                          for (final p in points)
                            [p.period, f.number(p.invoicesCount), f.money(p.cashTotal), f.money(p.instapayTotal), f.money(p.total)],
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class BestSellingTab extends ConsumerWidget {
  const BestSellingTab({super.key, required this.range});

  final ReportRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final value = ref.watch(bestSellingProvider(range));
    return _TabBody(
      children: [
        SectionCard(
          title: l.reportBestSelling,
          icon: Icons.emoji_events_outlined,
          trailing: CsvExportButton(type: ReportType.bestSelling, range: range),
          child: AsyncValueView<List<BestSellingItem>>(
            value: value,
            onRetry: () => ref.invalidate(bestSellingProvider(range)),
            data: (items) => items.isEmpty
                ? EmptyView(message: l.noData)
                : ReportTable(
                    columns: ['#', l.product, l.code, l.quantity, l.revenue],
                    rows: [
                      for (var i = 0; i < items.length; i++)
                        ['${i + 1}', items[i].productName, items[i].productCode, f.number(items[i].quantity), f.money(items[i].revenue)],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class LowStockTab extends ConsumerWidget {
  const LowStockTab({super.key, required this.range});

  final ReportRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(lowStockReportProvider(range));
    return _TabBody(
      children: [
        SectionCard(
          title: l.reportLowStock,
          icon: Icons.warning_amber_rounded,
          trailing: CsvExportButton(type: ReportType.lowStock, range: range),
          child: AsyncValueView<List<Product>>(
            value: value,
            onRetry: () => ref.invalidate(lowStockReportProvider(range)),
            data: (items) => items.isEmpty
                ? EmptyView(message: l.noLowStock, icon: Icons.check_circle_outline)
                : ReportTable(
                    columns: [l.product, l.code, l.available, l.reserved, l.minimumStock],
                    rows: [
                      for (final p in items)
                        [p.name, p.code, '${p.availableQuantity}', '${p.reservedQuantity ?? '—'}', '${p.minimumStock}'],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class InventoryMovementTab extends ConsumerStatefulWidget {
  const InventoryMovementTab({super.key, required this.range});

  final ReportRange range;

  @override
  ConsumerState<InventoryMovementTab> createState() => _InventoryMovementTabState();
}

class _InventoryMovementTabState extends ConsumerState<InventoryMovementTab> {
  Product? _product;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final key = (widget.range, _product?.id);
    final value = ref.watch(inventoryMovementProvider(key));
    return _TabBody(
      children: [
        SectionCard(
          title: l.reportInventoryMovement,
          icon: Icons.swap_vert,
          trailing: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InputChip(
                label: Text(_product?.name ?? l.allProducts),
                avatar: const Icon(Icons.inventory_2_outlined, size: 18),
                onPressed: () async {
                  final p = await pickProduct(context);
                  if (p != null) setState(() => _product = p);
                },
                onDeleted: _product == null ? null : () => setState(() => _product = null),
              ),
              CsvExportButton(
                type: ReportType.inventoryMovement,
                range: widget.range,
                extra: {'product_id': _product?.id},
              ),
            ],
          ),
          child: AsyncValueView<List<InventoryMovementItem>>(
            value: value,
            onRetry: () => ref.invalidate(inventoryMovementProvider(key)),
            data: (items) => items.isEmpty
                ? EmptyView(message: l.noData)
                : ReportTable(
                    columns: [l.type, l.transactionsCount, l.totalQuantity],
                    rows: [
                      for (final m in items) [l.txTypeLabel(m.type), f.number(m.transactionsCount), f.number(m.totalQuantity)],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class TechniciansTab extends ConsumerWidget {
  const TechniciansTab({super.key, required this.range});

  final ReportRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final value = ref.watch(technicianReportProvider(range));
    return _TabBody(
      children: [
        SectionCard(
          title: l.reportTechnicians,
          icon: Icons.engineering_outlined,
          trailing: CsvExportButton(type: ReportType.technicians, range: range),
          child: AsyncValueView<List<TechnicianPerformance>>(
            value: value,
            onRetry: () => ref.invalidate(technicianReportProvider(range)),
            data: (items) => items.isEmpty
                ? EmptyView(message: l.noData)
                : ReportTable(
                    columns: [l.technician, l.ordersTotal, l.statusDelivered, l.statusRejected, l.statusCancelled, l.deliveredOrdersValue],
                    rows: [
                      for (final t in items)
                        [t.name, f.number(t.ordersTotal), f.number(t.delivered), f.number(t.rejected), f.number(t.cancelled), f.money(t.deliveredValue)],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class DeliveryTab extends ConsumerWidget {
  const DeliveryTab({super.key, required this.range});

  final ReportRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final value = ref.watch(deliveryReportProvider(range));
    return _TabBody(
      children: [
        SectionCard(
          title: l.reportDelivery,
          icon: Icons.delivery_dining_outlined,
          trailing: CsvExportButton(type: ReportType.delivery, range: range),
          child: AsyncValueView<List<DeliveryPerformance>>(
            value: value,
            onRetry: () => ref.invalidate(deliveryReportProvider(range)),
            data: (items) => items.isEmpty
                ? EmptyView(message: l.noData)
                : ReportTable(
                    columns: [l.deliveryRep, l.assignedTotal, l.statusDelivered, l.inProgress, l.avgDeliveryTime],
                    rows: [
                      for (final d in items)
                        [d.name, f.number(d.assignedTotal), f.number(d.delivered), f.number(d.inProgress), f.minutes(d.avgDeliveryMinutes)],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

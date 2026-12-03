import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../constants/permissions.dart';
import '../../constants/roles.dart';
import '../../localization/l10n.dart';
import '../../models/audit_log.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/repository_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/dialogs.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/state_views.dart';
import 'invoice_printing.dart';
import 'invoice_providers.dart';
import 'widgets/audit_entry_tile.dart';
import 'widgets/invoice_view.dart';

class InvoiceDetailScreen extends ConsumerStatefulWidget {
  const InvoiceDetailScreen({super.key, required this.invoiceId});

  final int invoiceId;

  @override
  ConsumerState<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends ConsumerState<InvoiceDetailScreen> {
  bool _busy = false;

  int get id => widget.invoiceId;

  Future<void> _print(Invoice invoice) async {
    final ok = await InvoicePrinting.printInvoice(context, ref, invoice);
    if (ok) ref.invalidate(invoiceDetailProvider(id));
  }

  Future<void> _cancel(Invoice invoice) async {
    final l = context.l10n;
    final reason = await showReasonDialog(context, title: l.cancelInvoice, confirmLabel: l.cancelInvoice);
    if (reason == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(idempotencyRegistryProvider).holder('invoice:$id:cancel').run(
        {'reason': reason},
        (key) => ref.read(invoiceRepositoryProvider).cancel(id, reason: reason, idempotencyKey: key),
      );
      ref.invalidate(invoiceDetailProvider(id));
      ref.invalidate(invoiceHistoryProvider(id));
      if (mounted) showSuccessSnack(context, l.invoiceCancelled);
    } catch (e) {
      if (mounted) await showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showHistory() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FractionallySizedBox(heightFactor: .75, child: _HistorySheet(invoiceId: id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final value = ref.watch(invoiceDetailProvider(id));
    final user = ref.watch(currentUserProvider);
    final invoice = value.value;
    final canCancel = (user?.can(Permissions.invoicesCancel) ?? false) && invoice != null && !invoice.isCancelled;

    return AppPage(
      title: invoice?.invoiceNumber ?? l.invoice,
      actions: [
        IconButton(tooltip: l.history, icon: const Icon(Icons.history), onPressed: _showHistory),
      ],
      body: AsyncValueView<Invoice>(
        value: value,
        onRetry: () => ref.invalidate(invoiceDetailProvider(id)),
        data: (invoice) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            ContentWidth(
              maxWidth: 760,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.end,
                    children: [
                      if (invoice.orderId != null && (user?.can(Permissions.ordersViewAll) ?? false))
                        OutlinedButton.icon(
                          onPressed: () => context.push(RoutePaths.orderDetail(AppArea.manager, invoice.orderId!)),
                          icon: const Icon(Icons.receipt_long_outlined),
                          label: Text(l.viewOrder),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => InvoicePrinting.share(context, invoice),
                        icon: const Icon(Icons.share_outlined),
                        label: Text(l.share),
                      ),
                      FilledButton.icon(
                        key: const Key('invoice_print'),
                        onPressed: _busy ? null : () => _print(invoice),
                        icon: const Icon(Icons.print_outlined),
                        label: Text(invoice.printCount > 0 ? l.reprint : l.print),
                      ),
                      if (canCancel)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                          onPressed: _busy ? null : () => _cancel(invoice),
                          icon: const Icon(Icons.cancel_outlined),
                          label: Text(l.cancelInvoice),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InvoiceView(invoice: invoice),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistorySheet extends ConsumerWidget {
  const _HistorySheet({required this.invoiceId});

  final int invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(invoiceHistoryProvider(invoiceId));
    return Column(
      children: [
        Text(l.history, style: Theme.of(context).textTheme.titleMedium),
        Expanded(
          child: AsyncValueView<List<AuditLog>>(
            value: value,
            onRetry: () => ref.invalidate(invoiceHistoryProvider(invoiceId)),
            data: (entries) => entries.isEmpty
                ? EmptyView(message: l.noHistory)
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => AuditEntryTile(entry: entries[i]),
                  ),
          ),
        ),
      ],
    );
  }
}

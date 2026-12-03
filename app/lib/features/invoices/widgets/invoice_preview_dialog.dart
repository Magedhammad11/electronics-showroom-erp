import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../localization/l10n.dart';
import '../../../models/invoice.dart';
import '../invoice_printing.dart';
import 'invoice_view.dart';

/// Full-screen invoice preview (after POS checkout / order invoice).
Future<void> showInvoicePreview(BuildContext context, Invoice invoice) => showDialog<void>(
  context: context,
  builder: (_) => _InvoicePreviewDialog(invoice: invoice),
);

class _InvoicePreviewDialog extends ConsumerWidget {
  const _InvoicePreviewDialog({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Color(0xFF2E9E6A)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.saleCompleted, style: Theme.of(context).textTheme.titleMedium)),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: InvoiceView(invoice: invoice),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => InvoicePrinting.share(context, invoice),
                    icon: const Icon(Icons.share_outlined),
                    label: Text(l.share),
                  ),
                  FilledButton.icon(
                    onPressed: () => InvoicePrinting.printInvoice(context, ref, invoice),
                    icon: const Icon(Icons.print_outlined),
                    label: Text(l.print),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

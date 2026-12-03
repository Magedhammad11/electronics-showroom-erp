import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../localization/l10n.dart';
import '../../models/invoice.dart';
import '../../providers/repository_providers.dart';
import '../../services/pdf/invoice_pdf.dart';
import '../../shared/widgets/feedback.dart';

/// Print / reprint / share helpers for invoices.
abstract final class InvoicePrinting {
  /// Opens the system print dialog; on success calls
  /// `POST /invoices/{id}/printed`. Returns true if printed.
  static Future<bool> printInvoice(BuildContext context, WidgetRef ref, Invoice invoice) async {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    try {
      final printed = await Printing.layoutPdf(
        name: invoice.invoiceNumber,
        onLayout: (format) => buildInvoicePdf(invoice, l: l, locale: locale, format: format),
      );
      if (printed) {
        await ref.read(invoiceRepositoryProvider).markPrinted(invoice.id);
      }
      return printed;
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
      return false;
    }
  }

  /// Shares the PDF (download on web).
  static Future<void> share(BuildContext context, Invoice invoice) async {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    try {
      final bytes = await buildInvoicePdf(invoice, l: l, locale: locale);
      await Printing.sharePdf(bytes: bytes, filename: '${invoice.invoiceNumber}.pdf');
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }
}

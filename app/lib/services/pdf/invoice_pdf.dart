import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/invoice.dart';
import 'pdf_assets.dart';

const _navy = PdfColor.fromInt(0xFF0E2A47);
const _gold = PdfColor.fromInt(0xFFC8A24A);
const _muted = PdfColor.fromInt(0xFF6B7785);
const _danger = PdfColor.fromInt(0xFFD64545);

/// Builds the invoice PDF (A4 or the format chosen in the print dialog),
/// headed by the showroom name from Settings (white-label, no fixed logo),
/// with Arabic support (Cairo, RTL).
Future<Uint8List> buildInvoicePdf(
  Invoice invoice, {
  required AppLocalizations l,
  required String locale,
  PdfPageFormat format = PdfPageFormat.a4,
}) async {
  final theme = await PdfAssets.theme();
  final f = Formatters(locale);
  final rtl = locale.startsWith('ar');
  final store = invoice.store;
  final storeName = store?.name.isNotEmpty == true ? store!.name : l.appTitle;
  final doc = pw.Document(title: invoice.invoiceNumber, author: storeName);

  pw.Widget kv(String k, String v) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      children: [
        pw.SizedBox(width: 95, child: pw.Text(k, style: const pw.TextStyle(color: _muted, fontSize: 9))),
        pw.Expanded(child: pw.Text(v, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))),
      ],
    ),
  );

  pw.Widget total(String k, String v, {bool strong = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(k, style: pw.TextStyle(fontSize: strong ? 12 : 10, color: strong ? _navy : _muted)),
        pw.Text(
          v,
          style: pw.TextStyle(fontSize: strong ? 13 : 10, fontWeight: pw.FontWeight.bold, color: strong ? _navy : null),
        ),
      ],
    ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: format.copyWith(
        marginLeft: 28,
        marginRight: 28,
        marginTop: 28,
        marginBottom: 28,
      ),
      theme: theme,
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      header: (context) => pw.Column(
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      storeName,
                      style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _navy),
                    ),
                    if (store?.phone != null) pw.Text(store!.phone!, style: const pw.TextStyle(fontSize: 9)),
                    if (store?.address != null) pw.Text(store!.address!, style: const pw.TextStyle(fontSize: 9)),
                    if (store?.taxNumber != null)
                      pw.Text('${l.taxNumber}: ${store!.taxNumber}', style: const pw.TextStyle(fontSize: 9)),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(l.invoice, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _gold)),
                  pw.Text(invoice.invoiceNumber, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  pw.Text(f.dateTime(invoice.createdAt), style: const pw.TextStyle(fontSize: 9, color: _muted)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Container(height: 2, color: _gold),
          pw.SizedBox(height: 10),
        ],
      ),
      footer: (context) => pw.Column(
        children: [
          pw.Divider(color: _muted, thickness: .5),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(l.thankYou, style: const pw.TextStyle(fontSize: 9, color: _muted)),
              pw.Text('${context.pageNumber}/${context.pagesCount}', style: const pw.TextStyle(fontSize: 9, color: _muted)),
            ],
          ),
        ],
      ),
      build: (context) => [
        if (invoice.isCancelled)
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 10),
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: _danger, width: 1.5)),
            child: pw.Text(
              '${l.invoiceStatusCancelled}${invoice.cancelReason == null ? '' : ' — ${invoice.cancelReason}'}',
              style: pw.TextStyle(color: _danger, fontWeight: pw.FontWeight.bold),
            ),
          ),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                children: [
                  kv(l.customerName, invoice.customerName ?? l.walkInCustomer),
                  if (invoice.customerPhone != null) kv(l.phone, invoice.customerPhone!),
                  if (invoice.orderNumber != null) kv(l.order, invoice.orderNumber!),
                ],
              ),
            ),
            pw.SizedBox(width: 16),
            pw.Expanded(
              child: pw.Column(
                children: [
                  kv(l.paymentMethod, l.paymentLabel(invoice.paymentMethod)),
                  kv(l.source, l.invoiceSourceLabel(invoice.source)),
                  if (invoice.createdBy != null) kv(l.cashier, invoice.createdBy!.name),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.TableHelper.fromTextArray(
          headers: ['#', l.product, l.code, l.quantity, l.unitPrice, l.total],
          data: [
            for (var i = 0; i < invoice.items.length; i++)
              [
                '${i + 1}',
                invoice.items[i].productName,
                invoice.items[i].productCode,
                '${invoice.items[i].quantity}',
                f.money(invoice.items[i].unitPrice),
                f.money(invoice.items[i].totalPrice),
              ],
          ],
          headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: _navy),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignment: pw.Alignment.center,
          columnWidths: {
            0: const pw.FixedColumnWidth(22),
            1: const pw.FlexColumnWidth(3),
            2: const pw.FlexColumnWidth(1.4),
            3: const pw.FixedColumnWidth(36),
            4: const pw.FlexColumnWidth(1.6),
            5: const pw.FlexColumnWidth(1.6),
          },
          oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF4F1E8)),
          border: null,
        ),
        pw.SizedBox(height: 12),
        pw.Row(
          children: [
            pw.Spacer(),
            pw.SizedBox(
              width: 220,
              child: pw.Column(
                children: [
                  total(l.subtotal, f.money(invoice.subtotal)),
                  if (invoice.discount > 0) total(l.discount, '- ${f.money(invoice.discount)}'),
                  pw.Divider(color: _gold),
                  total(l.total, f.money(invoice.total), strong: true),
                ],
              ),
            ),
          ],
        ),
        if (invoice.notes != null && invoice.notes!.isNotEmpty) ...[
          pw.SizedBox(height: 12),
          pw.Text('${l.notes}: ${invoice.notes}', style: const pw.TextStyle(fontSize: 9)),
        ],
      ],
    ),
  );
  return doc.save();
}

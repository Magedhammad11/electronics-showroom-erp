import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/formatters.dart';
import '../../models/product.dart';
import 'pdf_assets.dart';

/// 60 × 40 mm shelf label: QR + barcode + name + code + price.
Future<Uint8List> buildProductLabelPdf(Product product, {required String locale, int copies = 1}) async {
  final theme = await PdfAssets.theme();
  final f = Formatters(locale);
  final rtl = locale.startsWith('ar');
  final format = PdfPageFormat(60 * PdfPageFormat.mm, 40 * PdfPageFormat.mm, marginAll: 2 * PdfPageFormat.mm);
  final qrData = (product.qrCode?.isNotEmpty ?? false) ? product.qrCode! : product.code;
  final barcodeData = (product.barcode?.isNotEmpty ?? false) ? product.barcode! : product.code;
  final doc = pw.Document(title: product.code);

  for (var i = 0; i < copies; i++) {
    doc.addPage(
      pw.Page(
        pageFormat: format,
        theme: theme,
        textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              product.name,
              maxLines: 2,
              style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 1),
            pw.Expanded(
              child: pw.Row(
                children: [
                  pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: qrData, width: 46, height: 46),
                  pw.SizedBox(width: 4),
                  pw.Expanded(
                    child: pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(product.code, style: const pw.TextStyle(fontSize: 7)),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          f.money(product.sellingPrice),
                          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 1),
            pw.BarcodeWidget(
              barcode: pw.Barcode.code128(),
              data: barcodeData,
              height: 22,
              textStyle: const pw.TextStyle(fontSize: 6),
            ),
          ],
        ),
      ),
    );
  }
  return doc.save();
}

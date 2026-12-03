import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Fonts for generated PDFs (Cairo via PdfGoogleFonts – supports Arabic).
/// Cached after the first successful load.
abstract final class PdfAssets {
  static pw.ThemeData? _theme;

  static Future<pw.ThemeData> theme() async {
    final cached = _theme;
    if (cached != null) return cached;
    final regular = await PdfGoogleFonts.cairoRegular();
    final bold = await PdfGoogleFonts.cairoBold();
    return _theme = pw.ThemeData.withFont(base: regular, bold: bold, fontFallback: [regular]);
  }
}

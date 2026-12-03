import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Locale-aware number / money / date formatting (intl).
class Formatters {
  Formatters(this.locale);

  factory Formatters.of(BuildContext context) =>
      Formatters(Localizations.localeOf(context).languageCode);

  final String locale;

  bool get isArabic => locale.startsWith('ar');

  String money(num? value) {
    final f = NumberFormat('#,##0.00', locale);
    final txt = f.format(value ?? 0);
    return isArabic ? '$txt ج.م' : 'EGP $txt';
  }

  String number(num? value) => NumberFormat.decimalPattern(locale).format(value ?? 0);

  String date(DateTime? d) =>
      d == null ? '—' : DateFormat.yMMMd(locale).format(d.toLocal());

  String dateTime(DateTime? d) => d == null
      ? '—'
      : DateFormat.yMMMd(locale).add_jm().format(d.toLocal());

  String time(DateTime? d) =>
      d == null ? '—' : DateFormat.jm(locale).format(d.toLocal());

  /// API query format `YYYY-MM-DD`.
  static String apiDate(DateTime d) => DateFormat('yyyy-MM-dd', 'en').format(d);

  String minutes(num? m) {
    if (m == null) return '—';
    final total = m.round();
    final h = total ~/ 60;
    final min = total % 60;
    if (h == 0) return isArabic ? '$min د' : '${min}m';
    return isArabic ? '$h س $min د' : '${h}h ${min}m';
  }
}

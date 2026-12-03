import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/platform/file_saver.dart';
import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/reports.dart';
import '../../../providers/repository_providers.dart';
import '../../../shared/widgets/feedback.dart';

/// "Download CSV" button for `GET /reports/{type}/export`.
class CsvExportButton extends ConsumerStatefulWidget {
  const CsvExportButton({super.key, required this.type, required this.range, this.extra = const {}});

  final String type;
  final ReportRange range;
  final Map<String, Object?> extra;

  @override
  ConsumerState<CsvExportButton> createState() => _CsvExportButtonState();
}

class _CsvExportButtonState extends ConsumerState<CsvExportButton> {
  bool _busy = false;

  Future<void> _export() async {
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      final file = await ref.read(reportRepositoryProvider).export(widget.type, widget.range, extra: widget.extra);
      await saveFile(bytes: file.bytes, fileName: file.filename, mimeType: 'text/csv');
      if (mounted) showSuccessSnack(context, l.exportedFile(file.filename));
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : _export,
      icon: _busy
          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.download_outlined),
      label: Text(context.l10n.downloadCsv),
    );
  }
}

/// Simple bar chart of sales totals per period.
class SalesBarChart extends StatelessWidget {
  const SalesBarChart({super.key, required this.points});

  final List<SalesPoint> points;

  @override
  Widget build(BuildContext context) {
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final maxY = points.fold<double>(0, (m, p) => p.total > m ? p.total : m);
    final step = (points.length / 8).ceil().clamp(1, 1000);
    return SizedBox(
      height: 260,
      child: Directionality(
        // Charts read left-to-right (time axis) in both languages.
        textDirection: TextDirection.ltr,
        child: BarChart(
          BarChartData(
            maxY: maxY <= 0 ? 1 : maxY * 1.15,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(color: theme.colorScheme.outlineVariant, strokeWidth: .6),
            ),
            borderData: FlBorderData(show: false),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => AppColors.navy,
                getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                  '${points[group.x].period}\n${f.money(rod.toY)}',
                  const TextStyle(color: Color(0xFFFFFFFF), fontWeight: FontWeight.w700),
                ),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 52,
                  getTitlesWidget: (value, meta) => Text(
                    NumberFormatCompact.format(value),
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= points.length || i % step != 0) return const SizedBox.shrink();
                    final label = points[i].period;
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        label.length > 5 ? label.substring(label.length - 5) : label,
                        style: theme.textTheme.labelSmall,
                      ),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < points.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: points[i].total,
                      width: points.length > 20 ? 8 : 16,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      gradient: const LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [AppColors.goldDark, AppColors.goldLight],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact axis labels (1.2K, 3.4M).
abstract final class NumberFormatCompact {
  static String format(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
    return v.toStringAsFixed(0);
  }
}

/// Horizontally scrollable data table.
class ReportTable extends StatelessWidget {
  const ReportTable({super.key, required this.columns, required this.rows});

  final List<String> columns;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStatePropertyAll(AppColors.navy.withValues(alpha: .08)),
        columns: [for (final c in columns) DataColumn(label: Text(c, style: const TextStyle(fontWeight: FontWeight.w800)))],
        rows: [
          for (final r in rows) DataRow(cells: [for (final c in r) DataCell(Text(c))]),
        ],
      ),
    );
  }
}

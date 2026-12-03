import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/reports.dart';
import '../../shared/widgets/app_page.dart';
import 'widgets/report_tabs.dart';

/// Reports with a shared date range and per-report CSV export.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportRange _range = ReportRange.thisMonth();

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(start: _range.from, end: _range.to),
    );
    if (picked != null) setState(() => _range = ReportRange(from: picked.start, to: picked.end));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final tabs = <(String, Widget)>[
      (l.reportSummary, SummaryTab(range: _range)),
      (l.reportBestSelling, BestSellingTab(range: _range)),
      (l.reportLowStock, LowStockTab(range: _range)),
      (l.reportInventoryMovement, InventoryMovementTab(range: _range)),
      (l.reportTechnicians, TechniciansTab(range: _range)),
      (l.reportDelivery, DeliveryTab(range: _range)),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: AppPage(
        title: l.navReports,
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.goldLight),
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range),
            label: Text('${f.date(_range.from)} → ${f.date(_range.to)}'),
          ),
        ],
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.goldLight,
          unselectedLabelColor: const Color(0xCCFFFFFF),
          indicatorColor: AppColors.gold,
          tabs: [for (final t in tabs) Tab(text: t.$1)],
        ),
        body: TabBarView(children: [for (final t in tabs) t.$2]),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/debouncer.dart';
import '../../localization/l10n.dart';
import '../../models/audit_log.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/admin_repository.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../invoices/widgets/audit_entry_tile.dart';

/// Audit logs (audit.view) with entity/action/date filters.
class AuditLogsScreen extends ConsumerStatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  ConsumerState<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends ConsumerState<AuditLogsScreen> {
  final _debouncer = Debouncer(const Duration(milliseconds: 500));
  String? _entityType;
  String? _action;
  DateTimeRange? _range;

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final repo = ref.read(auditRepositoryProvider);
    return AppPage(
      title: l.navAuditLogs,
      body: Column(
        children: [
          FilterBar(
            children: [
              SizedBox(
                width: 200,
                child: TextField(
                  decoration: InputDecoration(labelText: l.entityType, isDense: true),
                  onChanged: (v) => _debouncer(() => setState(() => _entityType = v.trim().isEmpty ? null : v.trim())),
                ),
              ),
              SizedBox(
                width: 200,
                child: TextField(
                  decoration: InputDecoration(labelText: l.action, isDense: true),
                  onChanged: (v) => _debouncer(() => setState(() => _action = v.trim().isEmpty ? null : v.trim())),
                ),
              ),
              DateRangeButton(range: _range, onChanged: (r) => setState(() => _range = r)),
            ],
          ),
          Expanded(
            child: PagedListView<AuditLog>(
              filterKey: Object.hash(_entityType, _action, _range),
              fetch: (page) => repo.list(
                page: page,
                filter: AuditFilter(
                  entityType: _entityType,
                  action: _action,
                  from: _range?.start,
                  to: _range?.end,
                ),
              ),
              itemBuilder: (context, entry) => ContentWidth(
                maxWidth: 1000,
                child: AuditEntryTile(entry: entry, showEntity: true),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

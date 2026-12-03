import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/audit_log.dart';

/// One audit entry (invoice history / audit logs) with expandable changes.
class AuditEntryTile extends StatelessWidget {
  const AuditEntryTile({super.key, required this.entry, this.showEntity = false});

  final AuditLog entry;
  final bool showEntity;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final hasChanges = entry.oldValues.isNotEmpty || entry.newValues.isNotEmpty;
    const encoder = JsonEncoder.withIndent('  ');
    final subtitle = [
      f.dateTime(entry.createdAt),
      if (entry.user != null) l.byUser(entry.user!.name),
      if (showEntity && entry.entityLabel.isNotEmpty) entry.entityLabel,
    ].join(' · ');

    final header = ListTile(
      leading: const CircleAvatar(child: Icon(Icons.history, size: 20)),
      title: Text(entry.action.isEmpty ? '—' : entry.action, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        entry.description == null ? subtitle : '$subtitle\n${entry.description}',
      ),
    );
    if (!hasChanges) return Card(child: header);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.history, size: 20)),
        title: Text(entry.action.isEmpty ? '—' : entry.action, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (entry.oldValues.isNotEmpty) ...[
            Text(l.oldValues, style: theme.textTheme.labelLarge),
            SelectableText(encoder.convert(entry.oldValues), style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            const SizedBox(height: 8),
          ],
          if (entry.newValues.isNotEmpty) ...[
            Text(l.newValues, style: theme.textTheme.labelLarge),
            SelectableText(encoder.convert(entry.newValues), style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

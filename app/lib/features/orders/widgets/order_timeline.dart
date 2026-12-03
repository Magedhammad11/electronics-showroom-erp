import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/order.dart';
import '../../../shared/widgets/status_chip.dart';

/// Vertical status timeline from `history`.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.history});

  final List<OrderHistoryEntry> history;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    if (history.isEmpty) {
      return Text(l.noHistory, style: TextStyle(color: theme.colorScheme.outline));
    }
    return Column(
      children: [
        for (var i = 0; i < history.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 34,
                  child: Column(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: orderStatusColor(history[i].toStatus).withValues(alpha: .15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          orderStatusIcon(history[i].toStatus),
                          size: 17,
                          color: orderStatusColor(history[i].toStatus),
                        ),
                      ),
                      if (i != history.length - 1)
                        Expanded(child: Container(width: 2, color: theme.colorScheme.outlineVariant)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16, top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.orderStatusLabel(history[i].toStatus),
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          [
                            f.dateTime(history[i].createdAt),
                            if (history[i].user != null) l.byUser(history[i].user!.name),
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                        ),
                        if (history[i].notes != null && history[i].notes!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(history[i].notes!, style: theme.textTheme.bodyMedium),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

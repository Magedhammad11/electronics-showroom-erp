import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_colors.dart';
import '../../../constants/order_status.dart';
import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../providers/realtime_providers.dart';
import '../../../services/realtime/pusher_client.dart';
import '../../../shared/widgets/status_chip.dart';

/// Greeting banner with live-connection indicator.
class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key, required this.name, this.subtitle});

  final String name;
  final String? subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final state = ref.watch(realtimeConnectionProvider).value ?? RealtimeConnectionState.disconnected;
    final live = state == RealtimeConnectionState.connected;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.navyLight],
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.welcomeUser(name),
                  style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle ?? f.date(DateTime.now()),
                  style: const TextStyle(color: AppColors.goldLight),
                ),
              ],
            ),
          ),
          Tooltip(
            message: live ? l.liveConnected : l.liveDisconnected,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 10, color: live ? AppColors.success : const Color(0xFF9E9E9E)),
                const SizedBox(width: 6),
                Text(
                  live ? l.live : l.offline,
                  style: const TextStyle(color: Color(0xFFFFFFFF), fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(width: 4, height: 20, color: AppColors.gold),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        ),
        if (trailing != null) Text(trailing!, style: TextStyle(color: theme.colorScheme.outline)),
      ],
    );
  }
}

/// Chips with the count of every order status.
class StatusBreakdown extends StatelessWidget {
  const StatusBreakdown({super.key, required this.counts});

  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in OrderStatus.all)
          Chip(
            avatar: Icon(orderStatusIcon(s), size: 16, color: orderStatusColor(s)),
            label: Text('${l.orderStatusLabel(s)}: ${counts[s] ?? 0}'),
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }
}

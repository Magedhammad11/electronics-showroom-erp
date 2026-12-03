import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/order.dart';
import '../../../shared/widgets/status_chip.dart';

/// Compact order row used in every order list.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.onTap, this.showTechnician = true});

  final Order order;
  final VoidCallback onTap;
  final bool showTechnician;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  OrderStatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 16),
                  const SizedBox(width: 6),
                  Expanded(child: Text('${order.customerName} · ${order.customerPhone}', overflow: TextOverflow.ellipsis)),
                ],
              ),
              if (order.fullAddress.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.place_outlined, size: 16),
                    const SizedBox(width: 6),
                    Expanded(child: Text(order.fullAddress, style: muted, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  if (showTechnician && order.technician != null) ...[
                    const Icon(Icons.engineering_outlined, size: 16),
                    const SizedBox(width: 4),
                    Flexible(child: Text(order.technician!.name, style: muted, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 12),
                  ],
                  Text(l.itemsCount(order.itemsCount), style: muted),
                  const Spacer(),
                  Text(
                    f.money(order.totalAmount),
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(f.dateTime(order.createdAt), style: muted),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/roles.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/order.dart';
import '../../providers/realtime_providers.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/status_chip.dart';
import 'order_providers.dart';
import 'widgets/order_actions_bar.dart';
import 'widgets/order_sections.dart';
import 'widgets/order_timeline.dart';

/// Order detail for every role; actions come from `allowed_actions`.
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId, required this.area});

  final int orderId;
  final AppArea area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(orderDetailProvider(orderId));

    // Live status updates.
    ref.listenRealtime((event) {
      if (event.order?.id == orderId) ref.invalidate(orderDetailProvider(orderId));
    });

    final order = value.value;
    return AppPage(
      title: order?.orderNumber ?? l.order,
      actions: [
        IconButton(
          tooltip: l.refresh,
          icon: const Icon(Icons.refresh),
          onPressed: () => ref.invalidate(orderDetailProvider(orderId)),
        ),
      ],
      body: AsyncValueView<Order>(
        value: value,
        onRetry: () => ref.invalidate(orderDetailProvider(orderId)),
        data: (order) => RefreshIndicator(
          onRefresh: () => ref.refresh(orderDetailProvider(orderId).future),
          child: _OrderDetailBody(order: order, area: area),
        ),
      ),
    );
  }
}

class _OrderDetailBody extends StatelessWidget {
  const _OrderDetailBody({required this.order, required this.area});

  final Order order;
  final AppArea area;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final wide = isWideLayout(context);

    final header = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        order.orderNumber,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${f.dateTime(order.createdAt)} · ${l.itemsCount(order.items.isEmpty ? order.itemsCount : order.items.length)}',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                      ),
                    ],
                  ),
                ),
                OrderStatusChip(status: order.status),
              ],
            ),
            if (order.allowedActions.isNotEmpty) ...[
              const Divider(height: 28),
              OrderActionsBar(order: order, area: area),
            ],
          ],
        ),
      ),
    );

    final timeline = SectionCard(
      title: l.statusTimeline,
      icon: Icons.timeline,
      child: OrderTimeline(history: order.history),
    );

    final content = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    OrderItemsCard(order: order),
                    const SizedBox(height: 12),
                    CustomerCard(order: order),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    OrderInfoCard(order: order),
                    const SizedBox(height: 12),
                    timeline,
                  ],
                ),
              ),
            ],
          )
        : Column(
            children: [
              OrderItemsCard(order: order),
              const SizedBox(height: 12),
              CustomerCard(order: order),
              const SizedBox(height: 12),
              OrderInfoCard(order: order),
              const SizedBox(height: 12),
              timeline,
            ],
          );

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        ContentWidth(
          child: Column(
            children: [header, const SizedBox(height: 12), content, const SizedBox(height: 40)],
          ),
        ),
      ],
    );
  }
}

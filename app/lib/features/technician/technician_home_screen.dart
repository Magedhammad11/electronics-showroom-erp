import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/order_status.dart';
import '../../constants/roles.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/dashboard.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/dashboard_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/status_chip.dart';
import '../manager/widgets/dashboard_header.dart';
import '../orders/widgets/order_card.dart';

/// Technician home: counts per status (GET /dashboard/technician).
class TechnicianHomeScreen extends ConsumerWidget {
  const TechnicianHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(technicianDashboardProvider);
    return AppPage(
      title: l.navHome,
      body: AsyncValueView<RoleDashboard>(
        value: value,
        onRetry: () => ref.invalidate(technicianDashboardProvider),
        data: (d) => RefreshIndicator(
          onRefresh: () => ref.refresh(technicianDashboardProvider.future),
          child: _Body(data: d),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.data});

  final RoleDashboard data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final user = ref.watch(currentUserProvider);
    final cart = ref.watch(technicianCartProvider);
    final active = data.sum([...OrderStatus.processing, ...OrderStatus.inDelivery]);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ContentWidth(
          maxWidth: 1000,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DashboardHeader(name: user?.name ?? ''),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: () => context.go(RoutePaths.technicianCatalog),
                    icon: const Icon(Icons.add_shopping_cart),
                    label: Text(l.newOrder),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.go(RoutePaths.technicianCart),
                    icon: Badge(
                      isLabelVisible: !cart.isEmpty,
                      label: Text('${cart.linesCount}'),
                      child: const Icon(Icons.shopping_cart_outlined),
                    ),
                    label: Text(l.navCart),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SectionTitle(title: l.myOrdersOverview, trailing: l.totalCount(data.ordersTotal)),
              const SizedBox(height: 10),
              KpiGrid(
                minTileWidth: 180,
                children: [
                  KpiCard(
                    label: l.statusPendingApproval,
                    value: f.number(data.count(OrderStatus.pendingApproval)),
                    icon: orderStatusIcon(OrderStatus.pendingApproval),
                    color: orderStatusColor(OrderStatus.pendingApproval),
                  ),
                  KpiCard(
                    label: l.tabActive,
                    value: f.number(active),
                    icon: orderStatusIcon(OrderStatus.preparing),
                    color: orderStatusColor(OrderStatus.preparing),
                  ),
                  KpiCard(
                    label: l.statusDelivered,
                    value: f.number(data.count(OrderStatus.delivered)),
                    icon: orderStatusIcon(OrderStatus.delivered),
                    color: orderStatusColor(OrderStatus.delivered),
                  ),
                  KpiCard(
                    label: l.statusRejected,
                    value: f.number(data.count(OrderStatus.rejected)),
                    icon: orderStatusIcon(OrderStatus.rejected),
                    color: orderStatusColor(OrderStatus.rejected),
                  ),
                  KpiCard(
                    label: l.statusCancelled,
                    value: f.number(data.count(OrderStatus.cancelled)),
                    icon: orderStatusIcon(OrderStatus.cancelled),
                    color: orderStatusColor(OrderStatus.cancelled),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              StatusBreakdown(counts: data.ordersByStatus),
              const SizedBox(height: 16),
              SectionCard(
                title: l.recentOrders,
                icon: Icons.receipt_long_outlined,
                trailing: TextButton(
                  onPressed: () => context.go(RoutePaths.technicianOrders),
                  child: Text(l.viewAll),
                ),
                child: data.recentOrders.isEmpty
                    ? EmptyView(message: l.noOrders)
                    : Column(
                        children: [
                          for (final o in data.recentOrders)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: OrderCard(
                                order: o,
                                showTechnician: false,
                                onTap: () => context.push(RoutePaths.orderDetail(AppArea.technician, o.id)),
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ],
    );
  }
}

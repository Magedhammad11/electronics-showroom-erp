import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../constants/order_status.dart';
import '../../constants/roles.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/dashboard.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/status_chip.dart';
import '../manager/widgets/dashboard_header.dart';
import '../orders/widgets/order_card.dart';

/// Delivery dashboard (GET /dashboard/delivery).
class DeliveryHomeScreen extends ConsumerWidget {
  const DeliveryHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(deliveryDashboardProvider);
    return AppPage(
      title: l.navHome,
      body: AsyncValueView<RoleDashboard>(
        value: value,
        onRetry: () => ref.invalidate(deliveryDashboardProvider),
        data: (d) => RefreshIndicator(
          onRefresh: () => ref.refresh(deliveryDashboardProvider.future),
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
    void goOrders() => context.go(RoutePaths.deliveryOrders);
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
              KpiGrid(
                minTileWidth: 170,
                children: [
                  KpiCard(
                    label: l.tabNewAssigned,
                    value: f.number(data.count(OrderStatus.assigned)),
                    icon: orderStatusIcon(OrderStatus.assigned),
                    color: orderStatusColor(OrderStatus.assigned),
                    onTap: goOrders,
                  ),
                  KpiCard(
                    label: l.statusReceived,
                    value: f.number(data.count(OrderStatus.received)),
                    icon: orderStatusIcon(OrderStatus.received),
                    color: orderStatusColor(OrderStatus.received),
                    onTap: goOrders,
                  ),
                  KpiCard(
                    label: l.statusOutForDelivery,
                    value: f.number(data.sum([OrderStatus.outForDelivery, OrderStatus.arrived])),
                    icon: orderStatusIcon(OrderStatus.outForDelivery),
                    color: orderStatusColor(OrderStatus.outForDelivery),
                    onTap: goOrders,
                  ),
                  KpiCard(
                    label: l.deliveredToday,
                    value: f.number(data.deliveredToday ?? 0),
                    icon: Icons.today,
                    color: AppColors.gold,
                  ),
                  KpiCard(
                    label: l.statusDelivered,
                    value: f.number(data.count(OrderStatus.delivered)),
                    icon: orderStatusIcon(OrderStatus.delivered),
                    color: orderStatusColor(OrderStatus.delivered),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: l.recentOrders,
                icon: Icons.local_shipping_outlined,
                trailing: TextButton(onPressed: goOrders, child: Text(l.viewAll)),
                child: data.recentOrders.isEmpty
                    ? EmptyView(message: l.noOrders)
                    : Column(
                        children: [
                          for (final o in data.recentOrders)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: OrderCard(
                                order: o,
                                onTap: () => context.push(RoutePaths.orderDetail(AppArea.delivery, o.id)),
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

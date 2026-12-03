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
import '../orders/widgets/order_card.dart';
import 'widgets/dashboard_header.dart';

/// Manager / Super Admin dashboard (GET /dashboard/manager), live refreshed.
class ManagerDashboardScreen extends ConsumerWidget {
  const ManagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(managerDashboardProvider);
    return AppPage(
      title: l.navDashboard,
      actions: [
        IconButton(
          tooltip: l.refresh,
          icon: const Icon(Icons.refresh),
          onPressed: () => ref.invalidate(managerDashboardProvider),
        ),
      ],
      body: AsyncValueView<ManagerDashboard>(
        value: value,
        onRetry: () => ref.invalidate(managerDashboardProvider),
        data: (d) => RefreshIndicator(
          onRefresh: () => ref.refresh(managerDashboardProvider.future),
          child: _DashboardBody(data: d),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.data});

  final ManagerDashboard data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final user = ref.watch(currentUserProvider);
    final wide = isWideLayout(context);
    void goOrders() => context.go(RoutePaths.managerOrders);

    final lowStock = SectionCard(
      title: l.lowStockProducts,
      icon: Icons.warning_amber_rounded,
      trailing: Pill(label: f.number(data.lowStockCount), color: AppColors.danger),
      child: data.lowStockProducts.isEmpty
          ? EmptyView(message: l.noLowStock, icon: Icons.check_circle_outline)
          : Column(
              children: [
                for (final p in data.lowStockProducts.take(8))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: NetImage(url: p.imageUrl, size: 40),
                    title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(p.code),
                    trailing: Text(
                      '${p.availableQuantity} / ${p.minimumStock}',
                      style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w800),
                    ),
                    onTap: () => context.push(RoutePaths.productDetail(p.id)),
                  ),
              ],
            ),
    );

    final recent = SectionCard(
      title: l.recentOrders,
      icon: Icons.receipt_long_outlined,
      trailing: TextButton(onPressed: goOrders, child: Text(l.viewAll)),
      child: data.recentOrders.isEmpty
          ? EmptyView(message: l.noOrders)
          : Column(
              children: [
                for (final o in data.recentOrders.take(8))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OrderCard(
                      order: o,
                      onTap: () => context.push(RoutePaths.orderDetail(AppArea.manager, o.id)),
                    ),
                  ),
              ],
            ),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DashboardHeader(name: user?.name ?? ''),
        const SizedBox(height: 16),
        KpiGrid(
          children: [
            KpiCard(label: l.salesToday, value: f.money(data.salesToday), icon: Icons.today, color: AppColors.gold,
                subtitle: l.invoicesTodayCount(data.invoicesToday)),
            KpiCard(label: l.salesTotal, value: f.money(data.salesTotal), icon: Icons.payments_outlined, color: AppColors.gold),
            KpiCard(label: l.kpiProducts, value: f.number(data.productsCount), icon: Icons.inventory_2_outlined),
            KpiCard(label: l.available, value: f.number(data.totalAvailable), icon: Icons.inventory_2_outlined, color: AppColors.success),
            KpiCard(label: l.reserved, value: f.number(data.totalReserved), icon: Icons.lock_clock_outlined, color: AppColors.warning),
            KpiCard(label: l.sold, value: f.number(data.totalSold), icon: Icons.sell_outlined, color: AppColors.iceBlue),
          ],
        ),
        const SizedBox(height: 20),
        SectionTitle(title: l.ordersOverview, trailing: l.totalCount(data.ordersTotal)),
        const SizedBox(height: 10),
        KpiGrid(
          minTileWidth: 180,
          children: [
            KpiCard(label: l.kpiNewOrders, value: f.number(data.newOrders), onTap: goOrders,
                icon: orderStatusIcon(OrderStatus.pendingApproval), color: orderStatusColor(OrderStatus.pendingApproval)),
            KpiCard(label: l.kpiPreparing, value: f.number(data.preparingOrders), onTap: goOrders,
                icon: orderStatusIcon(OrderStatus.preparing), color: orderStatusColor(OrderStatus.preparing),
                subtitle: l.kpiPreparingHint),
            KpiCard(label: l.kpiInDelivery, value: f.number(data.inDeliveryOrders), onTap: goOrders,
                icon: orderStatusIcon(OrderStatus.outForDelivery), color: orderStatusColor(OrderStatus.outForDelivery)),
            KpiCard(label: l.statusDelivered, value: f.number(data.count(OrderStatus.delivered)), onTap: goOrders,
                icon: orderStatusIcon(OrderStatus.delivered), color: orderStatusColor(OrderStatus.delivered)),
            KpiCard(label: l.statusCancelled, value: f.number(data.count(OrderStatus.cancelled)), onTap: goOrders,
                icon: orderStatusIcon(OrderStatus.cancelled), color: orderStatusColor(OrderStatus.cancelled)),
            KpiCard(label: l.statusRejected, value: f.number(data.count(OrderStatus.rejected)), onTap: goOrders,
                icon: orderStatusIcon(OrderStatus.rejected), color: orderStatusColor(OrderStatus.rejected)),
          ],
        ),
        const SizedBox(height: 12),
        StatusBreakdown(counts: data.ordersByStatus),
        const SizedBox(height: 20),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: recent),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: lowStock),
            ],
          )
        else ...[
          lowStock,
          const SizedBox(height: 12),
          recent,
        ],
        const SizedBox(height: 40),
      ],
    );
  }
}

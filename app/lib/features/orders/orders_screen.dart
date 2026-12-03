import 'package:material_ui/material_ui.dart';

import '../../constants/roles.dart';
import '../../localization/l10n.dart';
import 'order_providers.dart';
import 'widgets/orders_list.dart';

/// Manager / Super Admin: all orders with status tabs, search and date range.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => OrdersListPage(
    title: context.l10n.navOrders,
    tabs: managerOrderTabs,
    area: AppArea.manager,
    showDateFilter: true,
  );
}

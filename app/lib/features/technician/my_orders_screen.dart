import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/roles.dart';
import '../../localization/l10n.dart';
import '../../router/route_paths.dart';
import '../orders/order_providers.dart';
import '../orders/widgets/orders_list.dart';

/// Technician: my orders (live) + history tab.
class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return OrdersListPage(
      title: l.navMyOrders,
      tabs: technicianOrderTabs,
      area: AppArea.technician,
      showTechnician: false,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(RoutePaths.technicianCatalog),
        icon: const Icon(Icons.add),
        label: Text(l.newOrder),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../constants/roles.dart';
import '../../localization/l10n.dart';
import '../orders/order_providers.dart';
import '../orders/widgets/orders_list.dart';

/// Delivery rep: assigned → received → out for delivery → delivered history.
class DeliveryOrdersScreen extends StatelessWidget {
  const DeliveryOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => OrdersListPage(
    title: context.l10n.navMyDeliveries,
    tabs: deliveryOrderTabs,
    area: AppArea.delivery,
  );
}

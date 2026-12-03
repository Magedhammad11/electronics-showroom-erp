import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/order_status.dart';
import '../../models/order.dart';
import '../../models/user.dart';
import '../../providers/repository_providers.dart';

/// `GET /orders/{id}` (with items, history and allowed_actions).
final orderDetailProvider = FutureProvider.autoDispose.family<Order, int>(
  (ref, id) => ref.watch(orderRepositoryProvider).get(id),
);

/// Active delivery reps for the assign dialog.
final deliveryRepsProvider = FutureProvider.autoDispose<List<User>>(
  (ref) => ref.watch(userRepositoryProvider).deliveryReps(),
);

/// Status groups used as list tabs.
class OrderTab {
  const OrderTab(this.key, this.statuses);

  final String key;
  final List<String> statuses;
}

const managerOrderTabs = <OrderTab>[
  OrderTab('all', []),
  OrderTab('new', [OrderStatus.pendingApproval]),
  OrderTab('processing', OrderStatus.processing),
  OrderTab('in_delivery', OrderStatus.inDelivery),
  OrderTab('delivered', [OrderStatus.delivered]),
  OrderTab('closed', [OrderStatus.rejected, OrderStatus.cancelled]),
];

const technicianOrderTabs = <OrderTab>[
  OrderTab('all', []),
  OrderTab('new', [OrderStatus.pendingApproval]),
  OrderTab('active', [...OrderStatus.processing, ...OrderStatus.inDelivery]),
  OrderTab('history', OrderStatus.closed),
];

const deliveryOrderTabs = <OrderTab>[
  OrderTab('assigned', [OrderStatus.assigned]),
  OrderTab('received', [OrderStatus.received]),
  OrderTab('on_the_way', [OrderStatus.outForDelivery, OrderStatus.arrived]),
  OrderTab('delivered', [OrderStatus.delivered]),
];

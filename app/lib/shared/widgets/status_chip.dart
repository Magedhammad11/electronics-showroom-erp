import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/order_status.dart';
import '../../localization/l10n.dart';
import 'common.dart';

Color orderStatusColor(String status) => switch (status) {
  OrderStatus.pendingApproval => AppColors.warning,
  OrderStatus.approved => AppColors.iceBlue,
  OrderStatus.preparing => const Color(0xFF7E57C2),
  OrderStatus.readyForPickup => const Color(0xFF5C6BC0),
  OrderStatus.assigned => const Color(0xFF26A69A),
  OrderStatus.received => const Color(0xFF00897B),
  OrderStatus.outForDelivery => const Color(0xFF0288D1),
  OrderStatus.arrived => AppColors.goldDark,
  OrderStatus.delivered => AppColors.success,
  OrderStatus.rejected => AppColors.danger,
  OrderStatus.cancelled => const Color(0xFF8D6E63),
  _ => AppColors.navyLight,
};

IconData orderStatusIcon(String status) => switch (status) {
  OrderStatus.pendingApproval => Icons.hourglass_top_rounded,
  OrderStatus.approved => Icons.verified_outlined,
  OrderStatus.preparing => Icons.build_circle_outlined,
  OrderStatus.readyForPickup => Icons.inventory_outlined,
  OrderStatus.assigned => Icons.assignment_ind_outlined,
  OrderStatus.received => Icons.move_to_inbox_outlined,
  OrderStatus.outForDelivery => Icons.local_shipping_outlined,
  OrderStatus.arrived => Icons.place_outlined,
  OrderStatus.delivered => Icons.task_alt_rounded,
  OrderStatus.rejected => Icons.block_outlined,
  OrderStatus.cancelled => Icons.cancel_outlined,
  _ => Icons.circle_outlined,
};

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) => Pill(
    label: context.l10n.orderStatusLabel(status),
    color: orderStatusColor(status),
    icon: orderStatusIcon(status),
  );
}

class InvoiceStatusChip extends StatelessWidget {
  const InvoiceStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) => Pill(
    label: context.l10n.invoiceStatusLabel(status),
    color: status == InvoiceStatus.cancelled ? AppColors.danger : AppColors.success,
  );
}

class RecordStatusChip extends StatelessWidget {
  const RecordStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) => Pill(
    label: context.l10n.recordStatusLabel(status),
    color: status == RecordStatus.active ? AppColors.success : const Color(0xFF9E9E9E),
  );
}

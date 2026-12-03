import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_colors.dart';
import '../../../constants/order_actions.dart';
import '../../../constants/order_status.dart';
import '../../../constants/permissions.dart';
import '../../../constants/roles.dart';
import '../../../localization/l10n.dart';
import '../../../models/order.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/core_providers.dart';
import '../../../providers/repository_providers.dart';
import '../../../router/route_paths.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/feedback.dart';
import '../../invoices/widgets/invoice_preview_dialog.dart';
import '../order_providers.dart';
import 'order_dialogs.dart';

IconData orderActionIcon(String action) => switch (action) {
  OrderAction.approve => Icons.check_circle_outline,
  OrderAction.reject => Icons.block,
  OrderAction.prepare => Icons.build_outlined,
  OrderAction.ready => Icons.inventory_outlined,
  OrderAction.assignDelivery => Icons.assignment_ind_outlined,
  OrderAction.markReceived => Icons.move_to_inbox_outlined,
  OrderAction.markOutForDelivery => Icons.local_shipping_outlined,
  OrderAction.markArrived => Icons.place_outlined,
  OrderAction.confirmDelivery => Icons.task_alt,
  OrderAction.cancel => Icons.cancel_outlined,
  OrderAction.createInvoice => Icons.receipt_long_outlined,
  _ => Icons.play_arrow,
};

/// Action buttons rendered ONLY from `order.allowed_actions`.
class OrderActionsBar extends ConsumerStatefulWidget {
  const OrderActionsBar({super.key, required this.order, required this.area});

  final Order order;
  final AppArea area;

  @override
  ConsumerState<OrderActionsBar> createState() => _OrderActionsBarState();
}

class _OrderActionsBarState extends ConsumerState<OrderActionsBar> {
  String? _busyAction;

  Order get order => widget.order;

  List<String> get _actions {
    final known = OrderAction.displayOrder.where(order.allowedActions.contains).toList();
    final unknown = order.allowedActions.where((a) => !OrderAction.displayOrder.contains(a));
    return [...known, ...unknown];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final actions = _actions;
    if (actions.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.end,
      children: [
        for (final action in actions) _button(l, action),
      ],
    );
  }

  Widget _button(AppLocalizations l, String action) {
    final busy = _busyAction == action;
    final icon = busy
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(orderActionIcon(action));
    final onPressed = _busyAction != null ? null : () => _run(action);
    if (OrderAction.destructive.contains(action)) {
      return OutlinedButton.icon(
        key: Key('order_action_$action'),
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
        onPressed: onPressed,
        icon: icon,
        label: Text(l.orderActionLabel(action)),
      );
    }
    return FilledButton.icon(
      key: Key('order_action_$action'),
      onPressed: onPressed,
      icon: icon,
      label: Text(l.orderActionLabel(action)),
    );
  }

  Future<void> _run(String action) async {
    final l = context.l10n;
    final repo = ref.read(orderRepositoryProvider);
    final registry = ref.read(idempotencyRegistryProvider);
    final id = order.id;
    String scope(String a) => 'order:$id:$a';

    Future<void> execute(Future<void> Function() call, String successMessage) async {
      setState(() => _busyAction = action);
      try {
        await call();
        ref.invalidate(orderDetailProvider(id));
        if (mounted) showSuccessSnack(context, successMessage);
      } catch (e) {
        if (mounted) await showApiError(context, e);
      } finally {
        if (mounted) setState(() => _busyAction = null);
      }
    }

    switch (action) {
      case OrderAction.approve:
        if (!await showConfirmDialog(context, title: l.actionApprove, message: l.approveConfirm)) return;
        await execute(
          () => registry.holder(scope(action)).run(const {}, (key) => repo.approve(id, idempotencyKey: key)),
          l.orderApproved,
        );
      case OrderAction.reject:
        final reason = await showReasonDialog(context, title: l.actionReject, confirmLabel: l.actionReject);
        if (reason == null) return;
        await execute(
          () => registry.holder(scope(action)).run(
            {'reason': reason},
            (key) => repo.reject(id, reason: reason, idempotencyKey: key),
          ),
          l.orderRejected,
        );
      case OrderAction.prepare:
        if (!await showConfirmDialog(context, title: l.actionPrepare)) return;
        await execute(() => repo.prepare(id), l.orderUpdated);
      case OrderAction.ready:
        if (!await showConfirmDialog(context, title: l.actionReady)) return;
        await execute(() => repo.ready(id), l.orderUpdated);
      case OrderAction.assignDelivery:
        final rep = await pickDeliveryRep(context, currentId: order.delivery?.id);
        if (rep == null) return;
        await execute(
          () => registry.holder(scope(action)).run(
            {'delivery_id': rep.id},
            (key) => repo.assignDelivery(id, deliveryId: rep.id, idempotencyKey: key),
          ),
          l.deliveryAssigned(rep.name),
        );
      case OrderAction.markReceived:
      case OrderAction.markOutForDelivery:
      case OrderAction.markArrived:
        final status = switch (action) {
          OrderAction.markReceived => OrderStatus.received,
          OrderAction.markOutForDelivery => OrderStatus.outForDelivery,
          _ => OrderStatus.arrived,
        };
        if (!await showConfirmDialog(context, title: l.orderActionLabel(action))) return;
        await execute(
          () => registry.holder(scope(action)).run(
            {'status': status},
            (key) => repo.deliveryStatus(id, status: status, idempotencyKey: key),
          ),
          l.orderUpdated,
        );
      case OrderAction.confirmDelivery:
        final done = await context.push<bool>(RoutePaths.confirmDelivery(widget.area, id));
        if (done == true) ref.invalidate(orderDetailProvider(id));
      case OrderAction.cancel:
        final reason = await showReasonDialog(context, title: l.cancelOrder, confirmLabel: l.cancelOrder);
        if (reason == null) return;
        await execute(
          () => registry.holder(scope(action)).run(
            {'reason': reason},
            (key) => repo.cancel(id, reason: reason, idempotencyKey: key),
          ),
          l.orderCancelled,
        );
      case OrderAction.createInvoice:
        final method = await pickPaymentMethod(context, title: l.actionCreateInvoice);
        if (method == null || !mounted) return;
        setState(() => _busyAction = action);
        try {
          final invoice = await registry.holder(scope(action)).run(
            {'payment_method': method},
            (key) => repo.createInvoice(id, paymentMethod: method, idempotencyKey: key),
          );
          ref.invalidate(orderDetailProvider(id));
          if (!mounted) return;
          showSuccessSnack(context, l.invoiceCreated);
          final canView = ref.read(currentUserProvider)?.can(Permissions.invoicesView) ?? false;
          if (canView) {
            context.push(RoutePaths.invoiceDetail(invoice.id));
          } else {
            await showInvoicePreview(context, invoice);
          }
        } catch (e) {
          if (mounted) await showApiError(context, e);
        } finally {
          if (mounted) setState(() => _busyAction = null);
        }
      default:
        // Unknown action from a newer backend: nothing to do client side.
        break;
    }
  }
}

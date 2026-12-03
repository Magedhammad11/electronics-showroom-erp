import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../constants/app_constants.dart';
import '../../../localization/l10n.dart';
import '../../../models/user.dart';
import '../../../shared/widgets/state_views.dart';
import '../order_providers.dart';

/// Picks a delivery representative (GET /users/delivery-reps).
Future<User?> pickDeliveryRep(BuildContext context, {int? currentId}) => showDialog<User>(
  context: context,
  builder: (_) => _AssignDeliveryDialog(currentId: currentId),
);

class _AssignDeliveryDialog extends ConsumerWidget {
  const _AssignDeliveryDialog({this.currentId});

  final int? currentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final reps = ref.watch(deliveryRepsProvider);
    return AlertDialog(
      title: Text(l.assignDeliveryTitle),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      content: SizedBox(
        width: 420,
        height: 380,
        child: AsyncValueView<List<User>>(
          value: reps,
          onRetry: () => ref.invalidate(deliveryRepsProvider),
          data: (list) => list.isEmpty
              ? EmptyView(message: l.noDeliveryReps, icon: Icons.local_shipping_outlined)
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final rep = list[i];
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.delivery_dining)),
                      title: Text(rep.name),
                      subtitle: Text(rep.phone),
                      trailing: rep.id == currentId ? const Icon(Icons.check_circle, color: Color(0xFF2E9E6A)) : null,
                      onTap: () => Navigator.pop(context, rep),
                    );
                  },
                ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))],
    );
  }
}

/// Cash / InstaPay (a text label only – no payment integration).
Future<String?> pickPaymentMethod(BuildContext context, {String? title}) {
  final l = context.l10n;
  return showDialog<String>(
    context: context,
    builder: (context) {
      var selected = PaymentMethod.cash;
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(title ?? l.paymentMethod),
          content: SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: PaymentMethod.cash,
                icon: const Icon(Icons.payments_outlined),
                label: Text(l.paymentCash),
              ),
              ButtonSegment(
                value: PaymentMethod.instapay,
                icon: const Icon(Icons.phone_iphone),
                label: Text(l.paymentInstapay),
              ),
            ],
            selected: {selected},
            onSelectionChanged: (s) => setState(() => selected = s.first),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, selected), child: Text(l.confirm)),
          ],
        ),
      );
    },
  );
}

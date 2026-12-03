import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/launcher.dart';
import '../../../localization/l10n.dart';
import '../../../models/order.dart';
import '../../../shared/widgets/common.dart';

/// Items of an order with the backend-computed totals.
class OrderItemsCard extends StatelessWidget {
  const OrderItemsCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    return SectionCard(
      title: l.items,
      icon: Icons.shopping_bag_outlined,
      child: Column(
        children: [
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  NetImage(url: item.productImageUrl, size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          '${item.productCode} · ${item.quantity} × ${f.money(item.unitPrice)}',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                        ),
                      ],
                    ),
                  ),
                  Text(f.money(item.totalPrice), style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          const Divider(height: 20),
          Row(
            children: [
              Text(l.total, style: theme.textTheme.titleMedium),
              const Spacer(),
              Text(
                f.money(order.totalAmount),
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Customer info with tap-to-call and open-map.
class CustomerCard extends StatelessWidget {
  const CustomerCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SectionCard(
      title: l.customer,
      icon: Icons.person_pin_circle_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(label: l.customerName, value: order.customerName),
          InfoRow(
            label: l.phone,
            value: order.customerPhone,
            trailing: IconButton.filledTonal(
              tooltip: l.call,
              icon: const Icon(Icons.call),
              onPressed: () => Launcher.call(order.customerPhone),
            ),
          ),
          InfoRow(label: l.governorate, value: order.governorate),
          InfoRow(label: l.city, value: order.city),
          InfoRow(label: l.area, value: order.area),
          InfoRow(label: l.address, value: order.address),
          if (order.hasLocation)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.map_outlined),
                label: Text(l.openMap),
                onPressed: () => Launcher.openMap(order.latitude!, order.longitude!),
              ),
            ),
        ],
      ),
    );
  }
}

/// Order meta: people, notes, reasons, delivery proof.
class OrderInfoCard extends StatelessWidget {
  const OrderInfoCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    return SectionCard(
      title: l.orderDetails,
      icon: Icons.info_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(label: l.createdAt, value: f.dateTime(order.createdAt)),
          if (order.technician != null)
            InfoRow(
              label: l.technician,
              value: order.technician!.name,
              trailing: order.technician!.phone == null
                  ? null
                  : IconButton(
                      tooltip: l.call,
                      icon: const Icon(Icons.call_outlined),
                      onPressed: () => Launcher.call(order.technician!.phone!),
                    ),
            ),
          if (order.delivery != null)
            InfoRow(
              label: l.deliveryRep,
              value: order.delivery!.name,
              trailing: order.delivery!.phone == null
                  ? null
                  : IconButton(
                      tooltip: l.call,
                      icon: const Icon(Icons.call_outlined),
                      onPressed: () => Launcher.call(order.delivery!.phone!),
                    ),
            ),
          if (order.approvedBy != null)
            InfoRow(label: l.approvedBy, value: '${order.approvedBy!.name} · ${f.dateTime(order.approvedAt)}'),
          if (order.workDescription != null && order.workDescription!.isNotEmpty)
            InfoRow(label: l.workDescription, value: order.workDescription!),
          if (order.notes != null && order.notes!.isNotEmpty) InfoRow(label: l.notes, value: order.notes!),
          if (order.rejectionReason != null) InfoRow(label: l.rejectionReason, value: order.rejectionReason!),
          if (order.cancellationReason != null)
            InfoRow(
              label: l.cancellationReason,
              value: [order.cancellationReason!, if (order.cancelledBy != null) l.byUser(order.cancelledBy!.name)].join(' · '),
            ),
          if (order.deliveredAt != null) InfoRow(label: l.deliveredAt, value: f.dateTime(order.deliveredAt)),
          if (order.recipientName != null) InfoRow(label: l.recipientName, value: order.recipientName!),
          if (order.deliveryProofUrl != null || order.signatureUrl != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (order.deliveryProofUrl != null) _Proof(label: l.deliveryProof, url: order.deliveryProofUrl!),
                  if (order.signatureUrl != null) _Proof(label: l.signature, url: order.signatureUrl!),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Proof extends StatelessWidget {
  const _Proof({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 4),
        InkWell(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(url))),
          ),
          child: NetImage(url: url, size: 120, icon: Icons.image_outlined),
        ),
      ],
    );
  }
}

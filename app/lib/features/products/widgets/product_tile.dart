import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/product.dart';
import '../../../shared/widgets/common.dart';

/// Product row with the three quantities (manager views).
class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product, this.onTap, this.trailing});

  final Product product;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              NetImage(url: product.imageUrl, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (!product.isActive) Pill(label: l.statusInactive, color: const Color(0xFF9E9E9E)),
                        if (product.isLowStock) ...[
                          const SizedBox(width: 6),
                          Pill(label: l.lowStock, color: AppColors.danger, icon: Icons.warning_amber_rounded),
                        ],
                      ],
                    ),
                    Text(
                      [product.code, if (product.category != null) product.category!.name].join(' · '),
                      style: muted,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _Qty(label: l.available, value: product.availableQuantity, color: AppColors.success),
                        if (product.reservedQuantity != null)
                          _Qty(label: l.reserved, value: product.reservedQuantity!, color: AppColors.warning),
                        if (product.soldQuantity != null)
                          _Qty(label: l.sold, value: product.soldQuantity!, color: AppColors.iceBlue),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(f.money(product.sellingPrice), style: const TextStyle(fontWeight: FontWeight.w800)),
                  ?trailing,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Qty extends StatelessWidget {
  const _Qty({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text('$label: ', style: Theme.of(context).textTheme.bodySmall),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

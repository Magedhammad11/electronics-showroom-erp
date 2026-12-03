import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/product.dart';
import '../../../shared/widgets/common.dart';

/// Product card of the technician catalog with add-to-cart.
class CatalogProductCard extends StatelessWidget {
  const CatalogProductCard({
    super.key,
    required this.product,
    required this.inCart,
    required this.onAdd,
    required this.onTap,
  });

  final Product product;
  final int inCart;
  final VoidCallback onAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final outOfStock = product.availableQuantity <= 0;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  product.imageUrl == null
                      ? Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: Icon(Icons.inventory_2_outlined, size: 48, color: theme.colorScheme.outline),
                        )
                      : Image.network(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: Icon(Icons.inventory_2_outlined, size: 48, color: theme.colorScheme.outline),
                          ),
                        ),
                  if (inCart > 0)
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: Pill(label: l.inCartCount(inCart), color: AppColors.navy, icon: Icons.shopping_cart),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(product.code, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
                  if (product.description != null && product.description!.isNotEmpty)
                    Text(
                      product.description!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          f.money(product.sellingPrice),
                          style: theme.textTheme.titleSmall?.copyWith(color: AppColors.goldDark, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        outOfStock ? l.outOfStock : l.qtyAvailable(product.availableQuantity),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: outOfStock ? AppColors.danger : AppColors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: FilledButton.tonalIcon(
                onPressed: outOfStock ? null : onAdd,
                icon: const Icon(Icons.add_shopping_cart, size: 18),
                label: Text(l.addToCart),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

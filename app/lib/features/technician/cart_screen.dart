import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../providers/cart_provider.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/dialogs.dart';
import '../../shared/widgets/state_views.dart';
import 'widgets/quantity_stepper.dart';

/// Technician cart (edit qty, remove, estimated total).
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final cart = ref.watch(technicianCartProvider);
    final notifier = ref.read(technicianCartProvider.notifier);
    final theme = Theme.of(context);

    return AppPage(
      title: l.navCart,
      actions: [
        if (!cart.isEmpty)
          IconButton(
            tooltip: l.clearCart,
            icon: const Icon(Icons.remove_shopping_cart_outlined),
            onPressed: () async {
              if (await showConfirmDialog(context, title: l.clearCart, destructive: true)) notifier.clear();
            },
          ),
      ],
      body: cart.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EmptyView(message: l.cartEmpty, icon: Icons.shopping_cart_outlined),
                  FilledButton.icon(
                    onPressed: () => context.go(RoutePaths.technicianCatalog),
                    icon: const Icon(Icons.storefront),
                    label: Text(l.browseCatalog),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final item = cart.items[i];
                      final p = item.product;
                      return ContentWidth(
                        maxWidth: 900,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                NetImage(url: p.imageUrl, size: 60),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                                      Text('${p.code} · ${f.money(p.sellingPrice)}'),
                                      if (item.exceedsAvailable)
                                        Text(
                                          l.qtyAvailable(p.availableQuantity),
                                          style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                                        ),
                                      const SizedBox(height: 6),
                                      QuantityStepper(
                                        quantity: item.quantity,
                                        onChanged: (q) => notifier.setQuantity(p.id, q),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      tooltip: l.remove,
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => notifier.remove(p.id),
                                    ),
                                    Text(f.money(item.lineTotal), style: const TextStyle(fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Material(
                  elevation: 8,
                  color: theme.colorScheme.surface,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ContentWidth(
                        maxWidth: 900,
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(l.estimatedTotal, style: theme.textTheme.bodySmall),
                                  Text(
                                    f.money(cart.subtotal),
                                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  Text(l.finalPriceNote, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
                                ],
                              ),
                            ),
                            FilledButton.icon(
                              key: const Key('cart_checkout'),
                              onPressed: () => context.push(RoutePaths.technicianCheckout),
                              icon: const Icon(Icons.arrow_forward),
                              label: Text(l.continueToOrder),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

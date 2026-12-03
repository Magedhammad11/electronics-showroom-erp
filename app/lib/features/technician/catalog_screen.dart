import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../providers/cart_provider.dart';
import '../../providers/lookup_providers.dart';
import '../../providers/realtime_providers.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/product_repository.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../products/widgets/product_scan.dart';
import 'widgets/catalog_product_card.dart';
import 'widgets/quantity_stepper.dart';

/// Technician product catalog (active products only – enforced by the API).
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _controller = PagedListController();
  String _search = '';
  int? _categoryId;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(Product p, [int qty = 1]) {
    ref.read(technicianCartProvider.notifier).add(p, qty);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.productAdded(p.name)),
          action: SnackBarAction(
            label: context.l10n.navCart,
            onPressed: () => context.go(RoutePaths.technicianCart),
          ),
        ),
      );
  }

  Future<void> _scan() async {
    final p = await scanAndLookupProduct(context, ref);
    if (p != null && mounted) _showDetails(p);
  }

  void _showDetails(Product p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ProductSheet(product: p, onAdd: (q) => _add(p, q)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final categories = ref.watch(categoriesLookupProvider).value ?? const <Category>[];
    final cart = ref.watch(technicianCartProvider);
    final repo = ref.read(productRepositoryProvider);
    ref.listenRealtime((e) {
      if (e.isInventory) _controller.refresh();
    });

    return AppPage(
      title: l.navCatalog,
      actions: [IconButton(tooltip: l.scanCode, icon: const Icon(Icons.qr_code_scanner), onPressed: _scan)],
      floatingActionButton: cart.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.go(RoutePaths.technicianCart),
              icon: const Icon(Icons.shopping_cart_checkout),
              label: Text(l.cartWithCount(cart.linesCount)),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: SearchField(hint: l.searchProducts, onChanged: (v) => setState(() => _search = v)),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                ChoiceChip(
                  label: Text(l.all),
                  selected: _categoryId == null,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
                for (final c in categories) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(c.name),
                    selected: _categoryId == c.id,
                    onSelected: (_) => setState(() => _categoryId = c.id),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: PagedListView<Product>(
              controller: _controller,
              filterKey: Object.hash(_search, _categoryId),
              emptyMessage: l.noProducts,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisExtent: 320,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              fetch: (page) => repo.list(
                page: page,
                filter: ProductFilter(search: _search, categoryId: _categoryId),
              ),
              itemBuilder: (context, p) => CatalogProductCard(
                product: p,
                inCart: cart.quantityOf(p.id),
                onAdd: () => _add(p),
                onTap: () => _showDetails(p),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductSheet extends StatefulWidget {
  const _ProductSheet({required this.product, required this.onAdd});

  final Product product;
  final ValueChanged<int> onAdd;

  @override
  State<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<_ProductSheet> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final p = widget.product;
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: NetImage(url: p.imageUrl, size: 180, radius: 16)),
            const SizedBox(height: 16),
            Text(p.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            Text([p.code, if (p.category != null) p.category!.name].join(' · ')),
            const SizedBox(height: 8),
            Text(
              f.money(p.sellingPrice),
              style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.goldDark, fontWeight: FontWeight.w800),
            ),
            Text(l.qtyAvailable(p.availableQuantity)),
            if (p.description != null && p.description!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(p.description!),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                QuantityStepper(
                  quantity: _qty,
                  max: p.availableQuantity > 0 ? p.availableQuantity : null,
                  onChanged: (q) => setState(() => _qty = q),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: p.availableQuantity <= 0
                        ? null
                        : () {
                            widget.onAdd(_qty);
                            Navigator.pop(context);
                          },
                    icon: const Icon(Icons.add_shopping_cart),
                    label: Text(l.addToCart),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

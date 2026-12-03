import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/permissions.dart';
import '../../localization/l10n.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lookup_providers.dart';
import '../../providers/realtime_providers.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/product_repository.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../products/widgets/product_tile.dart';
import 'widgets/stock_dialogs.dart';

/// Stock overview (= GET /products with the 3 quantities) + stock-in/adjust.
class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _controller = PagedListController();
  String _search = '';
  int? _categoryId;
  bool _lowStock = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider);
    final canStockIn = user?.can(Permissions.inventoryManage) ?? false;
    final canAdjust = user?.can(Permissions.inventoryAdjust) ?? false;
    final categories = ref.watch(categoriesLookupProvider).value ?? const <Category>[];
    final repo = ref.read(productRepositoryProvider);
    ref.listenRealtime((e) {
      if (e.isInventory) _controller.refresh();
    });

    return AppPage(
      title: l.navInventory,
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFE9CF85)),
          onPressed: () => context.push(RoutePaths.managerTransactions),
          icon: const Icon(Icons.swap_vert),
          label: Text(l.transactions),
        ),
      ],
      body: Column(
        children: [
          FilterBar(
            children: [
              SizedBox(
                width: 320,
                child: SearchField(hint: l.searchProducts, onChanged: (v) => setState(() => _search = v)),
              ),
              FilterDropdown<int>(
                label: l.category,
                value: _categoryId,
                items: {for (final c in categories) c.id: c.name},
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              FilterChip(
                label: Text(l.lowStock),
                avatar: const Icon(Icons.warning_amber_rounded, size: 18),
                selected: _lowStock,
                onSelected: (v) => setState(() => _lowStock = v),
              ),
            ],
          ),
          Expanded(
            child: PagedListView<Product>(
              controller: _controller,
              filterKey: Object.hash(_search, _categoryId, _lowStock),
              emptyMessage: l.noProducts,
              fetch: (page) => repo.list(
                page: page,
                filter: ProductFilter(search: _search, categoryId: _categoryId, lowStock: _lowStock),
              ),
              itemBuilder: (context, p) => ContentWidth(
                maxWidth: 1000,
                child: ProductTile(
                  product: p,
                  onTap: () => context.push(RoutePaths.productDetail(p.id)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canStockIn)
                        IconButton(
                          tooltip: l.stockIn,
                          icon: const Icon(Icons.add_box_outlined),
                          onPressed: () async {
                            if (await showStockInDialog(context, p)) _controller.refresh();
                          },
                        ),
                      if (canAdjust)
                        IconButton(
                          tooltip: l.adjustStock,
                          icon: const Icon(Icons.tune),
                          onPressed: () async {
                            if (await showAdjustDialog(context, p)) _controller.refresh();
                          },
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

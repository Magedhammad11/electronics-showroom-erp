import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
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
import 'widgets/product_scan.dart';
import 'widgets/product_tile.dart';

/// Products list: search, category, status, low-stock filter, pagination,
/// scan-to-find.
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _controller = PagedListController();
  String _search = '';
  int? _categoryId;
  String? _status;
  bool _lowStock = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final product = await scanAndLookupProduct(context, ref);
    if (product != null && mounted) context.push(RoutePaths.productDetail(product.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final canManage = ref.watch(currentUserProvider)?.can(Permissions.productsManage) ?? false;
    final categories = ref.watch(categoriesLookupProvider).value ?? const <Category>[];
    final repo = ref.read(productRepositoryProvider);
    ref.listenRealtime((e) {
      if (e.isInventory) _controller.refresh();
    });

    return AppPage(
      title: l.navProducts,
      actions: [
        IconButton(tooltip: l.scanCode, icon: const Icon(Icons.qr_code_scanner), onPressed: _scan),
      ],
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () async {
                await context.push(RoutePaths.productNew);
                _controller.refresh();
              },
              icon: const Icon(Icons.add),
              label: Text(l.addProduct),
            )
          : null,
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
              if (canManage)
                FilterDropdown<String>(
                  label: l.status,
                  value: _status,
                  width: 150,
                  items: {for (final s in RecordStatus.all) s: l.recordStatusLabel(s)},
                  onChanged: (v) => setState(() => _status = v),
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
              filterKey: Object.hash(_search, _categoryId, _status, _lowStock),
              emptyMessage: l.noProducts,
              fetch: (page) => repo.list(
                page: page,
                filter: ProductFilter(
                  search: _search,
                  categoryId: _categoryId,
                  status: _status,
                  lowStock: _lowStock,
                ),
              ),
              itemBuilder: (context, p) => ContentWidth(
                maxWidth: 1000,
                child: ProductTile(
                  product: p,
                  onTap: () async {
                    await context.push(RoutePaths.productDetail(p.id));
                    _controller.refresh();
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

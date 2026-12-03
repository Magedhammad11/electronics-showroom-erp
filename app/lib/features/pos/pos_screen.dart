import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../core/utils/debouncer.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/product.dart';
import '../../providers/cart_provider.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/product_repository.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../../shared/widgets/scanner_page.dart';
import '../products/widgets/product_scan.dart';
import 'widgets/pos_cart_panel.dart';

/// Point of sale: search, USB-scanner field (Enter), camera scan, cart, checkout.
class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _field = TextEditingController();
  final _focus = FocusNode();
  final _debouncer = Debouncer(AppDefaults.searchDebounce);
  String _search = '';

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  void _addToCart(Product p) {
    ref.read(posCartProvider.notifier).add(p);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(duration: const Duration(seconds: 1), content: Text(context.l10n.productAdded(p.name))));
  }

  /// Enter pressed (USB barcode scanners type the code then Enter).
  Future<void> _onSubmitted(String value) async {
    final code = value.trim();
    if (code.isEmpty) return;
    final p = await lookupProductByCode(context, ref, code);
    if (!mounted) return;
    if (p != null) {
      _addToCart(p);
      _field.clear();
      setState(() => _search = '');
    } else {
      setState(() => _search = code);
    }
    _focus.requestFocus();
  }

  Future<void> _scanCamera() async {
    final code = await scanBarcode(context);
    if (code != null && mounted) await _onSubmitted(code);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final cartCount = ref.watch(posCartProvider).linesCount;

    final searchArea = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            key: const Key('pos_scan_field'),
            controller: _field,
            focusNode: _focus,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: l.posSearchHint,
              prefixIcon: const Icon(Icons.qr_code_2),
              suffixIcon: IconButton(
                tooltip: l.scanCode,
                icon: const Icon(Icons.photo_camera_outlined),
                onPressed: _scanCamera,
              ),
            ),
            onChanged: (v) => _debouncer(() {
              if (mounted) setState(() => _search = v.trim());
            }),
            onSubmitted: _onSubmitted,
          ),
        ),
        Expanded(child: _ProductResults(search: _search, onAdd: _addToCart)),
      ],
    );

    if (wide) {
      return AppPage(
        title: l.navPos,
        body: Row(
          children: [
            Expanded(child: searchArea),
            const VerticalDivider(width: 1),
            const SizedBox(width: 400, child: PosCartPanel()),
          ],
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: AppPage(
        title: l.navPos,
        bottom: TabBar(
          labelColor: AppColors.goldLight,
          unselectedLabelColor: const Color(0xCCFFFFFF),
          indicatorColor: AppColors.gold,
          tabs: [
            Tab(text: l.products),
            Tab(text: l.cartWithCount(cartCount)),
          ],
        ),
        body: TabBarView(children: [searchArea, const PosCartPanel()]),
      ),
    );
  }
}

class _ProductResults extends ConsumerWidget {
  const _ProductResults({required this.search, required this.onAdd});

  final String search;
  final ValueChanged<Product> onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final repo = ref.read(productRepositoryProvider);
    final theme = Theme.of(context);
    return PagedListView<Product>(
      filterKey: search,
      emptyMessage: l.noProducts,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisExtent: 112,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      fetch: (page) => repo.list(
        page: page,
        perPage: 30,
        filter: ProductFilter(search: search, status: RecordStatus.active),
      ),
      itemBuilder: (context, p) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: p.availableQuantity > 0 ? () => onAdd(p) : null,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                NetImage(url: p.imageUrl, size: 48),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(f.money(p.sellingPrice), style: const TextStyle(color: AppColors.goldDark, fontWeight: FontWeight.w800)),
                      Text(
                        p.availableQuantity > 0 ? l.qtyAvailable(p.availableQuantity) : l.outOfStock,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: p.availableQuantity > 0 ? AppColors.success : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

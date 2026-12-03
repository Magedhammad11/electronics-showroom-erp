import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/product.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/product_repository.dart';
import 'common.dart';
import 'inputs.dart';
import 'paged_list_view.dart';

/// Searchable product picker (used by filters).
Future<Product?> pickProduct(BuildContext context) => showDialog<Product>(
  context: context,
  builder: (_) => const _ProductPickerDialog(),
);

class _ProductPickerDialog extends ConsumerStatefulWidget {
  const _ProductPickerDialog();

  @override
  ConsumerState<_ProductPickerDialog> createState() => _ProductPickerDialogState();
}

class _ProductPickerDialogState extends ConsumerState<_ProductPickerDialog> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final repo = ref.read(productRepositoryProvider);
    return AlertDialog(
      title: Text(l.selectProduct),
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      content: SizedBox(
        width: 480,
        height: 520,
        child: Column(
          children: [
            SearchField(onChanged: (v) => setState(() => _search = v)),
            const SizedBox(height: 8),
            Expanded(
              child: PagedListView<Product>(
                filterKey: _search,
                padding: const EdgeInsets.symmetric(vertical: 4),
                separator: 0,
                fetch: (page) => repo.list(page: page, filter: ProductFilter(search: _search)),
                itemBuilder: (context, p) => ListTile(
                  leading: NetImage(url: p.imageUrl, size: 40),
                  title: Text(p.name),
                  subtitle: Text('${p.code} · ${f.money(p.sellingPrice)}'),
                  onTap: () => Navigator.pop(context, p),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))],
    );
  }
}

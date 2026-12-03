import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
import '../../localization/l10n.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../network/api_client.dart';
import '../../network/api_exception.dart';
import '../../providers/lookup_providers.dart';
import '../../providers/repository_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/utils/image_pick.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/state_views.dart';
import 'product_providers.dart';

/// Create (with initial_quantity) / edit a product + image upload.
class ProductFormScreen extends ConsumerWidget {
  const ProductFormScreen({super.key, this.productId});

  final int? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final id = productId;
    if (id == null) {
      return AppPage(title: l.addProduct, showBell: false, body: const _ProductForm());
    }
    final value = ref.watch(productDetailProvider(id));
    return AppPage(
      title: l.editProduct,
      showBell: false,
      body: AsyncValueView<Product>(
        value: value,
        onRetry: () => ref.invalidate(productDetailProvider(id)),
        data: (p) => _ProductForm(product: p),
      ),
    );
  }
}

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm({this.product});

  final Product? product;

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _code = TextEditingController(text: widget.product?.code);
  late final _sku = TextEditingController(text: widget.product?.sku);
  late final _barcode = TextEditingController(text: widget.product?.barcode);
  late final _description = TextEditingController(text: widget.product?.description);
  late final _purchase = TextEditingController(text: _num(widget.product?.purchasePrice));
  late final _selling = TextEditingController(text: _num(widget.product?.sellingPrice));
  late final _minStock = TextEditingController(text: '${widget.product?.minimumStock ?? 0}');
  final _initialQty = TextEditingController(text: '0');
  late int? _categoryId = widget.product?.categoryId ?? widget.product?.category?.id;
  late bool _active = widget.product?.isActive ?? true;
  UploadFile? _image;
  bool _busy = false;
  ApiException? _error;

  bool get _isEdit => widget.product != null;

  static String _num(num? v) => v == null ? '' : (v == v.roundToDouble() ? v.toInt().toString() : v.toString());

  @override
  void dispose() {
    for (final c in [_name, _code, _sku, _barcode, _description, _purchase, _selling, _minStock, _initialQty]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    final input = ProductInput(
      categoryId: _categoryId!,
      name: _name.text.trim(),
      code: _code.text.trim(),
      sku: _sku.text.trim(),
      barcode: _barcode.text.trim(),
      description: _description.text.trim(),
      purchasePrice: double.parse(_purchase.text.trim()),
      sellingPrice: double.parse(_selling.text.trim()),
      minimumStock: int.parse(_minStock.text.trim()),
      status: _active ? RecordStatus.active : RecordStatus.inactive,
      initialQuantity: _isEdit ? null : int.tryParse(_initialQty.text.trim()) ?? 0,
    );
    final repo = ref.read(productRepositoryProvider);
    try {
      final saved = _isEdit ? await repo.update(widget.product!.id, input) : await repo.create(input);
      if (_image != null) await repo.uploadImage(saved.id, _image!);
      ref.invalidate(productDetailProvider(saved.id));
      if (!mounted) return;
      showSuccessSnack(context, l.savedSuccessfully);
      if (_isEdit) {
        context.pop();
      } else {
        context.pushReplacement(RoutePaths.productDetail(saved.id));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
      if (!e.isValidation) await showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label, String field, {String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: _error?.fieldError(field),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final categories = ref.watch(allCategoriesProvider);
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    final digits = [FilteringTextInputFormatter.digitsOnly];

    Widget pair(Widget a, Widget b) => LayoutBuilder(
      builder: (context, c) => c.maxWidth < 520
          ? Column(children: [a, const SizedBox(height: 12), b])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)],
            ),
    );

    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ContentWidth(
            maxWidth: 820,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionCard(
                  title: l.productImage,
                  icon: Icons.image_outlined,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _image != null
                            ? Image.memory(_image!.bytes, width: 96, height: 96, fit: BoxFit.cover)
                            : NetImage(url: widget.product?.imageUrl, size: 96),
                      ),
                      const SizedBox(width: 16),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final img = await pickImageFile(context);
                          if (img != null) setState(() => _image = img);
                        },
                        icon: const Icon(Icons.upload_outlined),
                        label: Text(l.chooseImage),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: l.basicInfo,
                  icon: Icons.inventory_2_outlined,
                  child: Column(
                    children: [
                      categories.when(
                        data: (list) => DropdownButtonFormField<int>(
                          initialValue: list.any((c) => c.id == _categoryId) ? _categoryId : null,
                          isExpanded: true,
                          decoration: _dec(l.category, 'category_id'),
                          items: [
                            for (final Category c in list)
                              DropdownMenuItem(value: c.id, child: Text(c.name)),
                          ],
                          validator: (v) => v == null ? l.fieldRequired : null,
                          onChanged: (v) => setState(() => _categoryId = v),
                        ),
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(allCategoriesProvider)),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _name,
                        decoration: _dec(l.name, 'name'),
                        validator: (v) => requiredValidator(context, v),
                      ),
                      const SizedBox(height: 12),
                      pair(
                        TextFormField(
                          controller: _code,
                          decoration: _dec(l.code, 'code'),
                          validator: (v) => requiredValidator(context, v),
                        ),
                        TextFormField(
                          controller: _sku,
                          decoration: _dec(l.sku, 'sku'),
                          validator: (v) => requiredValidator(context, v),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _barcode,
                        decoration: _dec(l.barcode, 'barcode', hint: l.optional),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _description,
                        maxLines: 3,
                        decoration: _dec(l.description, 'description', hint: l.optional),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: l.pricingAndStock,
                  icon: Icons.sell_outlined,
                  child: Column(
                    children: [
                      pair(
                        TextFormField(
                          controller: _purchase,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: decimal,
                          decoration: _dec(l.purchasePrice, 'purchase_price'),
                          validator: (v) => numberValidator(context, v),
                        ),
                        TextFormField(
                          controller: _selling,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: decimal,
                          decoration: _dec(l.sellingPrice, 'selling_price'),
                          validator: (v) => numberValidator(context, v),
                        ),
                      ),
                      const SizedBox(height: 12),
                      pair(
                        TextFormField(
                          controller: _minStock,
                          keyboardType: TextInputType.number,
                          inputFormatters: digits,
                          decoration: _dec(l.minimumStock, 'minimum_stock'),
                          validator: (v) => numberValidator(context, v),
                        ),
                        _isEdit
                            ? const SizedBox.shrink()
                            : TextFormField(
                                controller: _initialQty,
                                keyboardType: TextInputType.number,
                                inputFormatters: digits,
                                decoration: _dec(l.initialQuantity, 'initial_quantity'),
                                validator: (v) => numberValidator(context, v, required: false),
                              ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.activeProduct),
                        subtitle: Text(l.activeProductHint),
                        value: _active,
                        onChanged: (v) => setState(() => _active = v),
                      ),
                    ],
                  ),
                ),
                if (_error != null && _error!.errors.isEmpty) ...[
                  const SizedBox(height: 12),
                  Text(l.errorMessage(_error), style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _busy ? null : _save,
                  icon: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(l.save),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

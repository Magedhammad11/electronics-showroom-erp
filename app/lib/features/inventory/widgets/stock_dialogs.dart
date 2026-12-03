import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../localization/l10n.dart';
import '../../../models/product.dart';
import '../../../network/api_exception.dart';
import '../../../providers/core_providers.dart';
import '../../../providers/repository_providers.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/inputs.dart';

/// Stock-in dialog (`POST /inventory/{product}/stock-in`). Returns true on success.
Future<bool> showStockInDialog(BuildContext context, Product product) async =>
    await showDialog<bool>(context: context, builder: (_) => _StockDialog(product: product, adjust: false)) ??
    false;

/// Adjust dialog (`POST /inventory/{product}/adjust`, reason required).
Future<bool> showAdjustDialog(BuildContext context, Product product) async =>
    await showDialog<bool>(context: context, builder: (_) => _StockDialog(product: product, adjust: true)) ??
    false;

class _StockDialog extends ConsumerStatefulWidget {
  const _StockDialog({required this.product, required this.adjust});

  final Product product;
  final bool adjust;

  @override
  ConsumerState<_StockDialog> createState() => _StockDialogState();
}

class _StockDialogState extends ConsumerState<_StockDialog> {
  final _form = GlobalKey<FormState>();
  late final _qty = TextEditingController(text: widget.adjust ? '${widget.product.availableQuantity}' : '');
  final _text = TextEditingController();
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    _qty.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(inventoryRepositoryProvider);
    final registry = ref.read(idempotencyRegistryProvider);
    final qty = int.parse(_qty.text.trim());
    final text = _text.text.trim();
    final id = widget.product.id;
    try {
      if (widget.adjust) {
        await registry.holder('inventory:$id:adjust').run(
          {'available_quantity': qty, 'reason': text},
          (key) => repo.adjust(id, availableQuantity: qty, reason: text, idempotencyKey: key),
        );
      } else {
        await registry.holder('inventory:$id:stock-in').run(
          {'quantity': qty, 'notes': text},
          (key) => repo.stockIn(id, quantity: qty, notes: text, idempotencyKey: key),
        );
      }
      if (!mounted) return;
      showSuccessSnack(context, widget.adjust ? l.stockAdjusted : l.stockAdded);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = widget.product;
    return AlertDialog(
      title: Text(widget.adjust ? l.adjustStock : l.stockIn),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${p.code} · ${l.available}: ${p.availableQuantity}'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _qty,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: widget.adjust ? l.newAvailableQuantity : l.quantity,
                  errorText: _error?.fieldError(widget.adjust ? 'available_quantity' : 'quantity'),
                ),
                validator: (v) => numberValidator(context, v, min: widget.adjust ? 0 : 1),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _text,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: widget.adjust ? l.reason : l.notes,
                  hintText: widget.adjust ? null : l.optional,
                  errorText: _error?.fieldError(widget.adjust ? 'reason' : 'notes'),
                ),
                validator: widget.adjust ? (v) => requiredValidator(context, v) : null,
              ),
              if (_error != null && _error!.errors.isEmpty) ...[
                const SizedBox(height: 10),
                Text(l.errorMessage(_error), style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(l.save),
        ),
      ],
    );
  }
}

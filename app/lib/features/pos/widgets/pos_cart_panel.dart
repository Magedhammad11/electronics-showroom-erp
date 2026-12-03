import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_colors.dart';
import '../../../constants/app_constants.dart';
import '../../../constants/permissions.dart';
import '../../../core/utils/formatters.dart';
import '../../../localization/l10n.dart';
import '../../../models/cart.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/core_providers.dart';
import '../../../providers/repository_providers.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/feedback.dart';
import '../../invoices/widgets/invoice_preview_dialog.dart';
import '../../technician/widgets/quantity_stepper.dart';
import '../pos_providers.dart';

/// POS cart: lines, customer, discount (pos.discount only), payment, checkout.
class PosCartPanel extends ConsumerStatefulWidget {
  const PosCartPanel({super.key});

  @override
  ConsumerState<PosCartPanel> createState() => _PosCartPanelState();
}

class _PosCartPanelState extends ConsumerState<PosCartPanel> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _discount;
  late final TextEditingController _notes;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final form = ref.read(posFormProvider);
    _name = TextEditingController(text: form.customerName);
    _phone = TextEditingController(text: form.customerPhone);
    _discount = TextEditingController(text: form.discount > 0 ? '${form.discount}' : '');
    _notes = TextEditingController(text: form.notes);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _discount.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _resetFields() {
    _name.clear();
    _phone.clear();
    _discount.clear();
    _notes.clear();
    ref.read(posFormProvider.notifier).reset();
  }

  Future<void> _checkout(bool allowDiscount) async {
    final l = context.l10n;
    final cart = ref.read(posCartProvider);
    if (cart.isEmpty || _busy) return;
    final form = ref.read(posFormProvider);
    if (allowDiscount && form.discount > cart.subtotal) {
      showErrorSnack(context, l.discountTooHigh);
      return;
    }
    setState(() => _busy = true);
    final input = form.toInput(cart, allowDiscount: allowDiscount);
    try {
      final invoice = await ref.read(idempotencyRegistryProvider).holder(posCheckoutScope).run(
        input.toJson(),
        (key) => ref.read(posRepositoryProvider).checkout(input, idempotencyKey: key),
      );
      ref.read(posCartProvider.notifier).clear();
      _resetFields();
      if (!mounted) return;
      await showInvoicePreview(context, invoice);
    } catch (e) {
      if (mounted) await showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final cart = ref.watch(posCartProvider);
    final form = ref.watch(posFormProvider);
    final notifier = ref.read(posCartProvider.notifier);
    final formNotifier = ref.read(posFormProvider.notifier);
    final allowDiscount = ref.watch(currentUserProvider)?.can(Permissions.posDiscount) ?? false;
    final discount = allowDiscount ? form.discount : 0.0;
    final total = estimatedTotal(cart.subtotal, discount);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Row(
                children: [
                  Text(l.cartWithCount(cart.linesCount), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  if (!cart.isEmpty)
                    TextButton.icon(
                      onPressed: notifier.clear,
                      icon: const Icon(Icons.remove_shopping_cart_outlined),
                      label: Text(l.clearCart),
                    ),
                ],
              ),
              if (cart.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Icon(Icons.qr_code_scanner, size: 48, color: theme.colorScheme.outline),
                      const SizedBox(height: 8),
                      Text(l.posEmptyHint, textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.outline)),
                    ],
                  ),
                ),
              for (final item in cart.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.product.name, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(
                                  '${item.product.code} · ${f.money(item.product.sellingPrice)}',
                                  style: theme.textTheme.bodySmall,
                                ),
                                if (item.exceedsAvailable)
                                  Text(
                                    l.qtyAvailable(item.product.availableQuantity),
                                    style: const TextStyle(color: AppColors.danger, fontSize: 12),
                                  ),
                                const SizedBox(height: 4),
                                QuantityStepper(
                                  quantity: item.quantity,
                                  onChanged: (q) => notifier.setQuantity(item.product.id, q),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              IconButton(
                                tooltip: l.remove,
                                icon: const Icon(Icons.close),
                                onPressed: () => notifier.remove(item.product.id),
                              ),
                              Text(f.money(item.lineTotal), style: const TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              SectionCard(
                title: l.customer,
                icon: Icons.person_outline,
                child: Column(
                  children: [
                    TextField(
                      controller: _name,
                      decoration: InputDecoration(labelText: l.customerName, hintText: l.optional, isDense: true),
                      onChanged: (v) => formNotifier.update((s) => s.copyWith(customerName: v)),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(labelText: l.phone, hintText: l.optional, isDense: true),
                      onChanged: (v) => formNotifier.update((s) => s.copyWith(customerPhone: v)),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _notes,
                      decoration: InputDecoration(labelText: l.notes, hintText: l.optional, isDense: true),
                      onChanged: (v) => formNotifier.update((s) => s.copyWith(notes: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SectionCard(
                title: l.payment,
                icon: Icons.payments_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(value: PaymentMethod.cash, icon: const Icon(Icons.payments_outlined), label: Text(l.paymentCash)),
                        ButtonSegment(value: PaymentMethod.instapay, icon: const Icon(Icons.phone_iphone), label: Text(l.paymentInstapay)),
                      ],
                      selected: {form.paymentMethod},
                      onSelectionChanged: (s) => formNotifier.update((f) => f.copyWith(paymentMethod: s.first)),
                    ),
                    if (allowDiscount) ...[
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('pos_discount'),
                        controller: _discount,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        decoration: InputDecoration(labelText: l.discount, isDense: true, prefixIcon: const Icon(Icons.discount_outlined)),
                        onChanged: (v) => formNotifier.update((s) => s.copyWith(discount: double.tryParse(v) ?? 0)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Material(
          elevation: 6,
          color: theme.colorScheme.surface,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TotalRow(label: l.subtotal, value: f.money(cart.subtotal)),
                  if (discount > 0) _TotalRow(label: l.discount, value: '- ${f.money(discount)}'),
                  _TotalRow(label: l.estimatedTotal, value: f.money(total), strong: true),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('pos_checkout'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.navyDark,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: cart.isEmpty || _busy ? null : () => _checkout(allowDiscount),
                      icon: _busy
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.point_of_sale),
                      label: Text(l.checkout),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label, style: strong ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium),
          const Spacer(),
          Text(
            value,
            style: (strong ? theme.textTheme.titleLarge : theme.textTheme.bodyMedium)?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

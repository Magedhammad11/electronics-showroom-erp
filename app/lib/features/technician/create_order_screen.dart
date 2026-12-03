import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/roles.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/order.dart';
import '../../network/api_exception.dart';
import '../../providers/cart_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/repository_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/inputs.dart';

/// Idempotency scope of the technician's order submission.
const createOrderScope = 'technician:create-order';

/// Customer + address form → POST /orders (Idempotency-Key required).
class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _governorate = TextEditingController();
  final _city = TextEditingController();
  final _area = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _work = TextEditingController();
  final _notes = TextEditingController();
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _governorate, _city, _area, _address, _lat, _lng, _work, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  CreateOrderInput _input() {
    final cart = ref.read(technicianCartProvider);
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    return CreateOrderInput(
      customerName: _name.text.trim(),
      customerPhone: _phone.text.trim(),
      governorate: _governorate.text.trim(),
      city: _city.text.trim(),
      area: _area.text.trim(),
      address: _address.text.trim(),
      latitude: double.tryParse(_lat.text.trim()),
      longitude: double.tryParse(_lng.text.trim()),
      workDescription: opt(_work),
      notes: opt(_notes),
      items: [
        for (final i in cart.items) OrderLineInput(productId: i.product.id, quantity: i.quantity),
      ],
    );
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    if (ref.read(technicianCartProvider).isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final input = _input();
    final holder = ref.read(idempotencyRegistryProvider).holder(createOrderScope);
    try {
      // Same payload after a network failure → same Idempotency-Key.
      final order = await holder.run(
        input.toJson(),
        (key) => ref.read(orderRepositoryProvider).create(input, idempotencyKey: key),
      );
      ref.read(technicianCartProvider.notifier).clear();
      if (!mounted) return;
      showSuccessSnack(context, l.orderCreated(order.orderNumber));
      context.go(RoutePaths.orderDetail(AppArea.technician, order.id));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
      if (e.isNetworkError) {
        showErrorSnack(context, e);
      } else if (!e.isValidation || e.errors.keys.any((k) => k.startsWith('items'))) {
        await showApiError(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label, String field, {String? hint, IconData? icon}) => InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon),
    errorText: _error?.fieldError(field),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final cart = ref.watch(technicianCartProvider);
    final coord = [FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]'))];

    Widget pair(Widget a, Widget b) => LayoutBuilder(
      builder: (context, c) => c.maxWidth < 520
          ? Column(children: [a, const SizedBox(height: 12), b])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)],
            ),
    );

    return AppPage(
      title: l.orderDetails,
      showBell: false,
      body: Form(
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
                    title: l.customer,
                    icon: Icons.person_outline,
                    child: Column(
                      children: [
                        pair(
                          TextFormField(
                            controller: _name,
                            decoration: _dec(l.customerName, 'customer_name', icon: Icons.person),
                            validator: (v) => requiredValidator(context, v),
                          ),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            decoration: _dec(l.phone, 'customer_phone', icon: Icons.phone),
                            validator: (v) => requiredValidator(context, v),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: l.address,
                    icon: Icons.place_outlined,
                    child: Column(
                      children: [
                        pair(
                          TextFormField(
                            controller: _governorate,
                            decoration: _dec(l.governorate, 'governorate'),
                            validator: (v) => requiredValidator(context, v),
                          ),
                          TextFormField(
                            controller: _city,
                            decoration: _dec(l.city, 'city'),
                            validator: (v) => requiredValidator(context, v),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _area,
                          decoration: _dec(l.area, 'area'),
                          validator: (v) => requiredValidator(context, v),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _address,
                          maxLines: 2,
                          decoration: _dec(l.detailedAddress, 'address'),
                          validator: (v) => requiredValidator(context, v),
                        ),
                        const SizedBox(height: 12),
                        pair(
                          TextFormField(
                            controller: _lat,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            inputFormatters: coord,
                            decoration: _dec(l.latitude, 'latitude', hint: l.optional),
                            validator: (v) => _coordValidator(v, 90),
                          ),
                          TextFormField(
                            controller: _lng,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            inputFormatters: coord,
                            decoration: _dec(l.longitude, 'longitude', hint: l.optional),
                            validator: (v) => _coordValidator(v, 180),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: l.workDetails,
                    icon: Icons.handyman_outlined,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _work,
                          maxLines: 2,
                          decoration: _dec(l.workDescription, 'work_description', hint: l.optional),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _notes,
                          maxLines: 2,
                          decoration: _dec(l.notes, 'notes', hint: l.optional),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: l.orderSummary,
                    icon: Icons.shopping_cart_outlined,
                    child: Column(
                      children: [
                        for (final i in cart.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Expanded(child: Text('${i.product.name} × ${i.quantity}')),
                                Text(f.money(i.lineTotal)),
                              ],
                            ),
                          ),
                        const Divider(),
                        Row(
                          children: [
                            Text(l.estimatedTotal),
                            const Spacer(),
                            Text(f.money(cart.subtotal), style: const TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_error != null && _error!.isNetworkError) ...[
                    const SizedBox(height: 12),
                    Text(l.retrySameOrderHint, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('submit_order'),
                    onPressed: (_busy || cart.isEmpty) ? null : _submit,
                    icon: _busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send),
                    label: Text(_error?.isNetworkError == true ? l.retry : l.submitOrder),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _coordValidator(String? v, double limit) {
    if (v == null || v.trim().isEmpty) return null;
    final d = double.tryParse(v.trim());
    if (d == null || d.abs() > limit) return context.l10n.invalidNumber;
    return null;
  }
}

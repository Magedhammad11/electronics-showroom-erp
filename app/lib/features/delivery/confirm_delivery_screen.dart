import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signature/signature.dart';

import '../../config/theme/app_colors.dart';
import '../../constants/roles.dart';
import '../../localization/l10n.dart';
import '../../models/app_settings.dart';
import '../../models/order.dart';
import '../../network/api_client.dart';
import '../../network/api_exception.dart';
import '../../providers/core_providers.dart';
import '../../providers/lookup_providers.dart';
import '../../providers/repository_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/utils/image_pick.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/state_views.dart';
import '../orders/order_providers.dart';

/// Confirm delivery: recipient, notes, proof photo, customer signature
/// (multipart POST /orders/{id}/confirm-delivery).
class ConfirmDeliveryScreen extends ConsumerWidget {
  const ConfirmDeliveryScreen({super.key, required this.orderId, required this.area});

  final int orderId;
  final AppArea area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final order = ref.watch(orderDetailProvider(orderId));
    final settings = ref.watch(appSettingsProvider);
    return AppPage(
      title: l.actionConfirmDelivery,
      showBell: false,
      body: AsyncValueView<Order>(
        value: order,
        onRetry: () => ref.invalidate(orderDetailProvider(orderId)),
        data: (o) => _ConfirmForm(
          order: o,
          area: area,
          // If settings cannot be loaded, assume proof is optional and let
          // the backend enforce `delivery_proof_required`.
          proofRequired: settings.value?.deliveryProofRequired ?? const AppSettings().deliveryProofRequired,
        ),
      ),
    );
  }
}

class _ConfirmForm extends ConsumerStatefulWidget {
  const _ConfirmForm({required this.order, required this.area, required this.proofRequired});

  final Order order;
  final AppArea area;
  final bool proofRequired;

  @override
  ConsumerState<_ConfirmForm> createState() => _ConfirmFormState();
}

class _ConfirmFormState extends ConsumerState<_ConfirmForm> {
  final _form = GlobalKey<FormState>();
  late final _recipient = TextEditingController(text: widget.order.customerName);
  final _notes = TextEditingController();
  final _signature = SignatureController(
    penStrokeWidth: 3,
    penColor: const Color(0xFF0E2A47),
    exportBackgroundColor: const Color(0xFFFFFFFF),
  );
  UploadFile? _proof;
  bool _busy = false;
  String? _localError;
  ApiException? _error;

  @override
  void dispose() {
    _recipient.dispose();
    _notes.dispose();
    _signature.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = context.l10n;
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    if (widget.proofRequired && (_proof == null || _signature.isEmpty)) {
      setState(() => _localError = l.proofRequiredError);
      return;
    }
    setState(() {
      _busy = true;
      _localError = null;
      _error = null;
    });
    try {
      final sigBytes = _signature.isEmpty ? null : await _signature.toPngBytes();
      final signature = sigBytes == null ? null : UploadFile(bytes: sigBytes, filename: 'signature.png');
      final payload = {
        'recipient_name': _recipient.text.trim(),
        'notes': _notes.text.trim(),
        'proof': _proof == null ? null : '${_proof!.filename}:${_proof!.bytes.length}',
        'signature_points': _signature.points.length,
      };
      final id = widget.order.id;
      await ref.read(idempotencyRegistryProvider).holder('order:$id:confirm_delivery').run(
        payload,
        (key) => ref.read(orderRepositoryProvider).confirmDelivery(
          id,
          recipientName: _recipient.text.trim(),
          notes: _notes.text.trim(),
          proofImage: _proof,
          signatureImage: signature,
          idempotencyKey: key,
        ),
      );
      ref.invalidate(orderDetailProvider(id));
      if (!mounted) return;
      showSuccessSnack(context, l.deliveryConfirmed);
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go(RoutePaths.orderDetail(widget.area, id));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
      await showApiError(context, e);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final o = widget.order;
    final requiredMark = widget.proofRequired ? ' *' : ' (${l.optional})';
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ContentWidth(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionCard(
                  title: o.orderNumber,
                  icon: Icons.receipt_long_outlined,
                  child: Column(
                    children: [
                      InfoRow(label: l.customerName, value: o.customerName),
                      InfoRow(label: l.phone, value: o.customerPhone),
                      InfoRow(label: l.address, value: o.fullAddress),
                      InfoRow(label: l.itemsLabel, value: o.items.map((e) => '${e.productName} × ${e.quantity}').join('، ')),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: l.recipient,
                  icon: Icons.how_to_reg_outlined,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _recipient,
                        decoration: InputDecoration(
                          labelText: l.recipientName,
                          errorText: _error?.fieldError('recipient_name'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notes,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: l.notes,
                          hintText: l.optional,
                          errorText: _error?.fieldError('notes'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: '${l.deliveryProof}$requiredMark',
                  icon: Icons.photo_camera_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_proof != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_proof!.bytes, height: 180, fit: BoxFit.cover),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final img = await pickImageFile(context);
                              if (img != null) setState(() => _proof = img);
                            },
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: Text(_proof == null ? l.takePhoto : l.changePhoto),
                          ),
                          if (_proof != null)
                            TextButton(onPressed: () => setState(() => _proof = null), child: Text(l.remove)),
                        ],
                      ),
                      if (_error?.fieldError('proof_image') != null)
                        Text(_error!.fieldError('proof_image')!, style: TextStyle(color: theme.colorScheme.error)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: '${l.customerSignature}$requiredMark',
                  icon: Icons.draw_outlined,
                  trailing: TextButton.icon(
                    onPressed: () => _signature.clear(),
                    icon: const Icon(Icons.refresh),
                    label: Text(l.clear),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: DecoratedBox(
                          decoration: BoxDecoration(border: Border.all(color: AppColors.gold)),
                          child: Signature(
                            controller: _signature,
                            height: 200,
                            backgroundColor: const Color(0xFFFFFFFF),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(l.signHere, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
                      if (_error?.fieldError('signature_image') != null)
                        Text(_error!.fieldError('signature_image')!, style: TextStyle(color: theme.colorScheme.error)),
                    ],
                  ),
                ),
                if (_localError != null) ...[
                  const SizedBox(height: 12),
                  Text(_localError!, style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('confirm_delivery_submit'),
                  onPressed: _busy ? null : _submit,
                  icon: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.task_alt),
                  label: Text(l.actionConfirmDelivery),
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

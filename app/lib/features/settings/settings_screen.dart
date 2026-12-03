import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../localization/l10n.dart';
import '../../models/app_settings.dart';
import '../../network/api_exception.dart';
import '../../providers/lookup_providers.dart';
import '../../providers/repository_providers.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/state_views.dart';

/// Store settings (settings.manage).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(appSettingsProvider);
    return AppPage(
      title: l.navSettings,
      body: AsyncValueView<AppSettings>(
        value: value,
        onRetry: () => ref.invalidate(appSettingsProvider),
        data: (s) => _SettingsForm(settings: s),
      ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.settings});

  final AppSettings settings;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.settings.storeName);
  late final _phone = TextEditingController(text: widget.settings.storePhone);
  late final _address = TextEditingController(text: widget.settings.storeAddress);
  late final _tax = TextEditingController(text: widget.settings.taxNumber);
  late bool _proofRequired = widget.settings.deliveryProofRequired;
  late bool _lowStockAlerts = widget.settings.lowStockAlerts;
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _tax.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    try {
      await ref.read(settingsRepositoryProvider).update(
        AppSettings(
          storeName: _name.text.trim(),
          storePhone: opt(_phone),
          storeAddress: opt(_address),
          taxNumber: opt(_tax),
          deliveryProofRequired: _proofRequired,
          lowStockAlerts: _lowStockAlerts,
        ),
      );
      ref.invalidate(appSettingsProvider);
      ref.invalidate(storeNameProvider);
      if (mounted) showSuccessSnack(context, l.savedSuccessfully);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
      if (!e.isValidation) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    InputDecoration dec(String label, String field) =>
        InputDecoration(labelText: label, errorText: _error?.fieldError(field));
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
                  title: l.storeInfo,
                  icon: Icons.storefront_outlined,
                  child: Column(
                    children: [
                      TextFormField(controller: _name, decoration: dec(l.storeName, 'store_name'), validator: (v) => requiredValidator(context, v)),
                      const SizedBox(height: 12),
                      TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: dec(l.storePhone, 'store_phone')),
                      const SizedBox(height: 12),
                      TextFormField(controller: _address, maxLines: 2, decoration: dec(l.storeAddress, 'store_address')),
                      const SizedBox(height: 12),
                      TextFormField(controller: _tax, decoration: dec(l.taxNumber, 'tax_number')),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: l.operations,
                  icon: Icons.tune,
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.deliveryProofRequired),
                        subtitle: Text(l.deliveryProofRequiredHint),
                        value: _proofRequired,
                        onChanged: (v) => setState(() => _proofRequired = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.lowStockAlerts),
                        subtitle: Text(l.lowStockAlertsHint),
                        value: _lowStockAlerts,
                        onChanged: (v) => setState(() => _lowStockAlerts = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _busy ? null : _save,
                  icon: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(l.save),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

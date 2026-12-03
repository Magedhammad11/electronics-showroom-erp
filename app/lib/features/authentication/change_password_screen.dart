import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../localization/l10n.dart';
import '../../network/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/feedback.dart';

/// PUT /auth/password.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).changePassword(
        currentPassword: _current.text,
        password: _password.text,
        confirmation: _confirm.text,
      );
      if (!mounted) return;
      showSuccessSnack(context, context.l10n.passwordChanged);
      Navigator.of(context).maybePop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppPage(
      title: l.changePassword,
      showBell: false,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ContentWidth(
            maxWidth: 520,
            child: SectionCard(
              child: Form(
                key: _form,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l.currentPassword,
                        errorText: _error?.fieldError('current_password'),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? l.fieldRequired : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l.newPassword,
                        errorText: _error?.fieldError('password'),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return l.fieldRequired;
                        if (v.length < 8) return l.passwordTooShort;
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirm,
                      obscureText: true,
                      decoration: InputDecoration(labelText: l.confirmPassword),
                      validator: (v) => v != _password.text ? l.passwordsDontMatch : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (_error != null && _error!.errors.isEmpty) ...[
                      const SizedBox(height: 12),
                      Text(l.errorMessage(_error), style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(l.save),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

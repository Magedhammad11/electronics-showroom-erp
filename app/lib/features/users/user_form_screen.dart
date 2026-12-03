import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
import '../../localization/l10n.dart';
import '../../models/role.dart';
import '../../models/user.dart';
import '../../network/api_exception.dart';
import '../../providers/repository_providers.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/state_views.dart';
import 'user_providers.dart';

/// Create / edit user (password optional on edit).
class UserFormScreen extends ConsumerWidget {
  const UserFormScreen({super.key, this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final id = userId;
    if (id == null) return AppPage(title: l.addUser, showBell: false, body: const _UserForm());
    final value = ref.watch(userDetailProvider(id));
    return AppPage(
      title: l.editUser,
      showBell: false,
      body: AsyncValueView<User>(
        value: value,
        onRetry: () => ref.invalidate(userDetailProvider(id)),
        data: (u) => _UserForm(user: u),
      ),
    );
  }
}

class _UserForm extends ConsumerStatefulWidget {
  const _UserForm({this.user});

  final User? user;

  @override
  ConsumerState<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends ConsumerState<_UserForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user?.name);
  late final _email = TextEditingController(text: widget.user?.email);
  late final _phone = TextEditingController(text: widget.user?.phone);
  final _password = TextEditingController();
  late int? _roleId = widget.user?.role?.id;
  late bool _active = widget.user?.isActive ?? true;
  bool _busy = false;
  ApiException? _error;

  bool get _isEdit => widget.user != null;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    final input = UserInput(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      roleId: _roleId!,
      status: _active ? RecordStatus.active : RecordStatus.inactive,
      password: _password.text.isEmpty ? null : _password.text,
    );
    final repo = ref.read(userRepositoryProvider);
    try {
      if (_isEdit) {
        await repo.update(widget.user!.id, input);
        ref.invalidate(userDetailProvider(widget.user!.id));
      } else {
        await repo.create(input);
      }
      if (!mounted) return;
      showSuccessSnack(context, l.savedSuccessfully);
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
      if (!e.isValidation) await showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final roles = ref.watch(assignableRolesProvider);
    InputDecoration dec(String label, String field, {String? hint}) =>
        InputDecoration(labelText: label, hintText: hint, errorText: _error?.fieldError(field));

    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ContentWidth(
            maxWidth: 640,
            child: SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(controller: _name, decoration: dec(l.name, 'name'), validator: (v) => requiredValidator(context, v)),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: dec(l.email, 'email'),
                    validator: (v) => requiredValidator(context, v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: dec(l.phone, 'phone'),
                    validator: (v) => requiredValidator(context, v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: dec(l.password, 'password', hint: _isEdit ? l.passwordKeepHint : null),
                    validator: (v) {
                      if (!_isEdit && (v == null || v.isEmpty)) return l.fieldRequired;
                      if (v != null && v.isNotEmpty && v.length < 8) return l.passwordTooShort;
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  roles.when(
                    data: (list) {
                      final options = [...list];
                      final current = widget.user?.role;
                      if (current != null && !options.any((r) => r.id == current.id)) options.add(current);
                      return DropdownButtonFormField<int>(
                        initialValue: options.any((r) => r.id == _roleId) ? _roleId : null,
                        isExpanded: true,
                        decoration: dec(l.role, 'role_id'),
                        items: [
                          for (final Role r in options)
                            DropdownMenuItem(value: r.id, child: Text(l.roleLabel(r.name, r.label))),
                        ],
                        validator: (v) => v == null ? l.fieldRequired : null,
                        onChanged: (v) => setState(() => _roleId = v),
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(assignableRolesProvider)),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.statusActive),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                  if (_error != null && _error!.errors.isEmpty)
                    Text(l.errorMessage(_error), style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  const SizedBox(height: 12),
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
          ),
        ],
      ),
    );
  }
}

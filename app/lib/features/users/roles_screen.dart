import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/roles.dart';
import '../../localization/l10n.dart';
import '../../models/role.dart';
import '../../network/api_exception.dart';
import '../../providers/repository_providers.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/dialogs.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/state_views.dart';
import 'user_providers.dart';

/// Roles & permissions (roles.manage – Super Admin only).
class RolesScreen extends ConsumerWidget {
  const RolesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(rolesProvider);

    Future<void> edit([Role? role]) async {
      final saved = await showDialog<bool>(context: context, builder: (_) => _RoleDialog(role: role));
      if (saved == true) ref.invalidate(rolesProvider);
    }

    Future<void> delete(Role role) async {
      final ok = await showConfirmDialog(
        context,
        title: l.deleteRole,
        message: l.confirmDeleteNamed(role.label),
        destructive: true,
        confirmLabel: l.delete,
      );
      if (!ok) return;
      try {
        await ref.read(roleRepositoryProvider).delete(role.id);
        ref.invalidate(rolesProvider);
        if (context.mounted) showSuccessSnack(context, l.deletedSuccessfully);
      } catch (e) {
        if (context.mounted) await showApiError(context, e);
      }
    }

    return AppPage(
      title: l.navRoles,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => edit(),
        icon: const Icon(Icons.add_moderator_outlined),
        label: Text(l.addRole),
      ),
      body: AsyncValueView<List<Role>>(
        value: value,
        onRetry: () => ref.invalidate(rolesProvider),
        data: (roles) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
          itemCount: roles.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final r = roles[i];
            final base = RoleNames.all.contains(r.name);
            return ContentWidth(
              maxWidth: 900,
              child: Card(
                child: ListTile(
                  leading: Icon(base ? Icons.shield : Icons.shield_outlined, color: const Color(0xFFC8A24A)),
                  title: Text(l.roleLabel(r.name, r.label), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    [r.name, l.permissionsCount(r.permissions.length), if (r.description != null) r.description!].join(' · '),
                  ),
                  onTap: () => edit(r),
                  trailing: base
                      ? null
                      : IconButton(tooltip: l.delete, icon: const Icon(Icons.delete_outline), onPressed: () => delete(r)),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RoleDialog extends ConsumerStatefulWidget {
  const _RoleDialog({this.role});

  final Role? role;

  @override
  ConsumerState<_RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends ConsumerState<_RoleDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.role?.name);
  late final _label = TextEditingController(text: widget.role?.label);
  late final _description = TextEditingController(text: widget.role?.description);
  late final Set<String> _selected = {...?widget.role?.permissions};
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    _name.dispose();
    _label.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(roleRepositoryProvider);
    final description = _description.text.trim().isEmpty ? null : _description.text.trim();
    try {
      if (widget.role == null) {
        await repo.create(
          name: _name.text.trim(),
          label: _label.text.trim(),
          description: description,
          permissions: _selected.toList(),
        );
      } else {
        await repo.update(
          widget.role!.id,
          label: _label.text.trim(),
          description: description,
          permissions: _selected.toList(),
        );
      }
      if (!mounted) return;
      showSuccessSnack(context, l.savedSuccessfully);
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
    final perms = ref.watch(permissionsListProvider);
    return AlertDialog(
      title: Text(widget.role == null ? l.addRole : l.editRole),
      content: SizedBox(
        width: 560,
        height: 560,
        child: Form(
          key: _form,
          child: ListView(
            children: [
              TextFormField(
                controller: _name,
                enabled: widget.role == null,
                decoration: InputDecoration(labelText: l.roleKey, errorText: _error?.fieldError('name')),
                validator: (v) => requiredValidator(context, v),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _label,
                decoration: InputDecoration(labelText: l.label, errorText: _error?.fieldError('label')),
                validator: (v) => requiredValidator(context, v),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _description,
                decoration: InputDecoration(labelText: l.description, hintText: l.optional),
              ),
              const SizedBox(height: 12),
              Text(l.permissions, style: Theme.of(context).textTheme.titleSmall),
              perms.when(
                data: (list) {
                  final groups = <String, List<PermissionItem>>{};
                  for (final p in list) {
                    groups.putIfAbsent(p.group ?? '', () => []).add(p);
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final g in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Text(g.key, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFC8A24A))),
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final p in g.value)
                              FilterChip(
                                label: Text(p.label ?? p.name),
                                tooltip: p.name,
                                selected: _selected.contains(p.name),
                                onSelected: (v) => setState(() => v ? _selected.add(p.name) : _selected.remove(p.name)),
                              ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(permissionsListProvider)),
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
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(l.save),
        ),
      ],
    );
  }
}

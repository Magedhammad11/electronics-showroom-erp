import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
import '../../constants/roles.dart';
import '../../localization/l10n.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repository_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/dialogs.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../../shared/widgets/status_chip.dart';

enum _UserAction { edit, toggle, delete }

/// Users list (users.manage) with role/status/search filters.
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  final _controller = PagedListController();
  String _search = '';
  String? _role;
  String? _status;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onAction(_UserAction action, User user) async {
    final l = context.l10n;
    final repo = ref.read(userRepositoryProvider);
    try {
      switch (action) {
        case _UserAction.edit:
          await context.push(RoutePaths.userEdit(user.id));
        case _UserAction.toggle:
          final next = user.isActive ? RecordStatus.inactive : RecordStatus.active;
          await repo.update(
            user.id,
            UserInput(
              name: user.name,
              email: user.email,
              phone: user.phone,
              roleId: user.role?.id ?? 0,
              status: next,
            ),
          );
          if (mounted) showSuccessSnack(context, l.savedSuccessfully);
        case _UserAction.delete:
          final ok = await showConfirmDialog(
            context,
            title: l.deleteUser,
            message: l.confirmDeleteNamed(user.name),
            destructive: true,
            confirmLabel: l.delete,
          );
          if (!ok) return;
          await repo.delete(user.id);
          if (mounted) showSuccessSnack(context, l.deletedSuccessfully);
      }
      _controller.refresh();
    } catch (e) {
      if (mounted) await showApiError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final me = ref.watch(currentUserProvider);
    final repo = ref.read(userRepositoryProvider);
    return AppPage(
      title: l.navUsers,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push(RoutePaths.userNew);
          _controller.refresh();
        },
        icon: const Icon(Icons.person_add_alt),
        label: Text(l.addUser),
      ),
      body: Column(
        children: [
          FilterBar(
            children: [
              SizedBox(width: 320, child: SearchField(hint: l.searchUsers, onChanged: (v) => setState(() => _search = v))),
              FilterDropdown<String>(
                label: l.role,
                value: _role,
                width: 180,
                items: {for (final r in RoleNames.all) r: l.roleLabel(r)},
                onChanged: (v) => setState(() => _role = v),
              ),
              FilterDropdown<String>(
                label: l.status,
                value: _status,
                width: 150,
                items: {for (final s in RecordStatus.all) s: l.recordStatusLabel(s)},
                onChanged: (v) => setState(() => _status = v),
              ),
            ],
          ),
          Expanded(
            child: PagedListView<User>(
              controller: _controller,
              filterKey: Object.hash(_search, _role, _status),
              fetch: (page) => repo.list(page: page, search: _search, role: _role, status: _status),
              itemBuilder: (context, u) => ContentWidth(
                maxWidth: 960,
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text(u.name.isEmpty ? '?' : u.name.characters.first)),
                    title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${l.roleLabel(u.roleName, u.role?.label)} · ${u.email} · ${u.phone}'),
                    onTap: () => _onAction(_UserAction.edit, u),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RecordStatusChip(status: u.status),
                        if (u.id != me?.id)
                          PopupMenuButton<_UserAction>(
                            onSelected: (a) => _onAction(a, u),
                            itemBuilder: (_) => [
                              PopupMenuItem(value: _UserAction.edit, child: Text(l.edit)),
                              PopupMenuItem(
                                value: _UserAction.toggle,
                                child: Text(u.isActive ? l.deactivate : l.activate),
                              ),
                              PopupMenuItem(value: _UserAction.delete, child: Text(l.delete)),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../localization/l10n.dart';
import '../../providers/auth_provider.dart';
import '../../providers/preferences_providers.dart';
import '../../router/route_paths.dart';
import 'dialogs.dart';

enum _MenuAction { profile, language, theme, password, logout }

/// Avatar menu: profile, language toggle, theme toggle, change password, logout.
class AccountMenu extends ConsumerWidget {
  const AccountMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider);
    final locale = ref.watch(localeProvider);
    final mode = ref.watch(themeModeProvider);
    if (user == null) return const SizedBox.shrink();
    final area = RoutePaths.areaOf(user);

    return PopupMenuButton<_MenuAction>(
      tooltip: l.account,
      icon: CircleAvatar(
        radius: 16,
        backgroundColor: const Color(0xFFC8A24A),
        child: Text(
          user.name.isEmpty ? '?' : user.name.characters.first.toUpperCase(),
          style: const TextStyle(color: Color(0xFF0E2A47), fontWeight: FontWeight.w800),
        ),
      ),
      onSelected: (action) async {
        switch (action) {
          case _MenuAction.profile:
            context.push(RoutePaths.profileFor(area));
          case _MenuAction.password:
            context.push(RoutePaths.passwordFor(area));
          case _MenuAction.language:
            await ref.read(localeProvider.notifier).toggle();
          case _MenuAction.theme:
            await ref.read(themeModeProvider.notifier).toggle();
          case _MenuAction.logout:
            final ok = await showConfirmDialog(context, title: l.logout, message: l.logoutConfirm);
            if (ok) await ref.read(authControllerProvider.notifier).logout();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(l.roleLabel(user.roleName, user.role?.label)),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: _MenuAction.profile,
          child: ListTile(leading: const Icon(Icons.person_outline), title: Text(l.profile)),
        ),
        PopupMenuItem(
          value: _MenuAction.language,
          child: ListTile(
            leading: const Icon(Icons.translate),
            title: Text(locale.languageCode == 'ar' ? 'English' : 'العربية'),
          ),
        ),
        PopupMenuItem(
          value: _MenuAction.theme,
          child: ListTile(
            leading: Icon(mode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            title: Text(mode == ThemeMode.dark ? l.lightMode : l.darkMode),
          ),
        ),
        PopupMenuItem(
          value: _MenuAction.password,
          child: ListTile(leading: const Icon(Icons.lock_reset), title: Text(l.changePassword)),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: _MenuAction.logout,
          child: ListTile(
            leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
            title: Text(l.logout),
          ),
        ),
      ],
    );
  }
}

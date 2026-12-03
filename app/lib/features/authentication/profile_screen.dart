import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../providers/auth_provider.dart';
import '../../providers/preferences_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/dialogs.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/status_chip.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final user = ref.watch(currentUserProvider);
    final locale = ref.watch(localeProvider);
    final mode = ref.watch(themeModeProvider);
    if (user == null) return const SizedBox.shrink();
    final area = RoutePaths.areaOf(user);
    final theme = Theme.of(context);

    return AppPage(
      title: l.profile,
      body: RefreshIndicator(
        onRefresh: () async {
          try {
            await ref.read(authControllerProvider.notifier).refreshUser();
          } catch (e) {
            if (context.mounted) showErrorSnack(context, e);
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ContentWidth(
              maxWidth: 720,
              child: Column(
                children: [
                  SectionCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: AppColors.gold,
                          child: Text(
                            user.name.isEmpty ? '?' : user.name.characters.first,
                            style: const TextStyle(fontSize: 28, color: AppColors.navyDark, fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                              Text(l.roleLabel(user.roleName, user.role?.label)),
                              const SizedBox(height: 6),
                              RecordStatusChip(status: user.status),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: l.accountInfo,
                    icon: Icons.badge_outlined,
                    child: Column(
                      children: [
                        InfoRow(label: l.email, value: user.email),
                        InfoRow(label: l.phone, value: user.phone),
                        InfoRow(label: l.memberSince, value: f.date(user.createdAt)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: l.preferences,
                    icon: Icons.tune,
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.translate),
                          title: Text(l.language),
                          trailing: SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'ar', label: Text('العربية')),
                              ButtonSegment(value: 'en', label: Text('English')),
                            ],
                            selected: {locale.languageCode},
                            onSelectionChanged: (s) =>
                                ref.read(localeProvider.notifier).setLocale(Locale(s.first)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.palette_outlined),
                          title: Text(l.theme),
                          trailing: SegmentedButton<ThemeMode>(
                            segments: [
                              ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode_outlined), tooltip: l.lightMode),
                              ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode_outlined), tooltip: l.darkMode),
                              ButtonSegment(value: ThemeMode.system, icon: const Icon(Icons.brightness_auto_outlined), tooltip: l.systemMode),
                            ],
                            selected: {mode},
                            onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).setMode(s.first),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.lock_reset),
                          title: Text(l.changePassword),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push(RoutePaths.passwordFor(area)),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.logout, color: theme.colorScheme.error),
                          title: Text(l.logout, style: TextStyle(color: theme.colorScheme.error)),
                          onTap: () async {
                            final ok = await showConfirmDialog(context, title: l.logout, message: l.logoutConfirm);
                            if (ok) await ref.read(authControllerProvider.notifier).logout();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

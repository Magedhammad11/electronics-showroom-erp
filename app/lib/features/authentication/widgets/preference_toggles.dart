import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../localization/l10n.dart';
import '../../../providers/preferences_providers.dart';

/// Language + theme quick toggles (login screen / profile).
class PreferenceToggles extends ConsumerWidget {
  const PreferenceToggles({super.key, this.onDark = false});

  final bool onDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final locale = ref.watch(localeProvider);
    final mode = ref.watch(themeModeProvider);
    final color = onDark ? const Color(0xFFFFFFFF) : null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          key: const Key('toggle_language'),
          style: TextButton.styleFrom(foregroundColor: color),
          onPressed: () => ref.read(localeProvider.notifier).toggle(),
          icon: const Icon(Icons.translate),
          label: Text(locale.languageCode == 'ar' ? 'English' : 'العربية'),
        ),
        IconButton(
          key: const Key('toggle_theme'),
          color: color,
          tooltip: mode == ThemeMode.dark ? l.lightMode : l.darkMode,
          onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          icon: Icon(mode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
        ),
      ],
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'config/theme/app_theme.dart';
import 'localization/l10n.dart';
import 'providers/preferences_providers.dart';
import 'providers/realtime_providers.dart';
import 'router/app_router.dart';
import 'shared/widgets/feedback.dart';

class AlmasApp extends ConsumerWidget {
  const AlmasApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    // Keeps the realtime connection bound to the auth state.
    ref.watch(realtimeServiceProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      scaffoldMessengerKey: scaffoldMessengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      // Bridges ThemeData/MaterialLocalizations for packages that still import
      // package:flutter/material.dart (fl_chart, printing, mobile_scanner...).
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(child: child ?? const SizedBox()),
    );
  }
}

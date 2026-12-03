import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../localization/l10n.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/brand_logo.dart';

/// Restores the session (token → GET /auth/me). The router redirects once
/// the auth state is known.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final l = context.l10n;
    final error = auth.restoreError;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navy, AppColors.navyDark],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLogo(size: 84, onDark: true, vertical: true),
              const SizedBox(height: 32),
              if (error == null)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(color: AppColors.gold, strokeWidth: 3),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    l.errorMessage(error),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFFFFFF)),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.navyDark,
                  ),
                  onPressed: () => ref.read(authControllerProvider.notifier).restore(),
                  icon: const Icon(Icons.refresh),
                  label: Text(l.retry),
                ),
                TextButton(
                  onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                  child: Text(l.logout, style: const TextStyle(color: AppColors.goldLight)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

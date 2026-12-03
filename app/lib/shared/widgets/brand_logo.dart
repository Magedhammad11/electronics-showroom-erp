import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../localization/l10n.dart';
import '../../providers/lookup_providers.dart';

/// White-label brand mark: a store icon on a gold tile (no fixed logo, so the
/// same system can be used by any showroom).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldLight, AppColors.gold],
        ),
      ),
      child: Icon(Icons.storefront_rounded, color: AppColors.navyDark, size: size * .58),
    );
  }
}

/// Brand mark + the showroom name set by the manager in Settings
/// (`store_name`, read from the public `GET /settings/public`). Falls back to
/// the generic app title.
class BrandLogo extends ConsumerWidget {
  const BrandLogo({super.key, this.size = 52, this.onDark = false, this.vertical = false});

  final double size;
  final bool onDark;
  final bool vertical;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final name = ref.watch(storeNameProvider).value?.trim() ?? '';
    final title = name.isEmpty ? l.appTitle : name;
    final text = Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: vertical ? TextAlign.center : TextAlign.start,
      style: TextStyle(
        color: onDark ? const Color(0xFFFFFFFF) : Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w800,
        fontSize: size * .36,
        height: 1.2,
      ),
    );

    if (vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [BrandMark(size: size), SizedBox(height: size * .25), text],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [BrandMark(size: size), SizedBox(width: size * .25), Flexible(child: text)],
    );
  }
}

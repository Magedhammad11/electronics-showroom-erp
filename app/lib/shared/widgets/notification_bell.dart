import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../localization/l10n.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../router/route_paths.dart';

/// Bell icon with the unread badge; opens the notifications list.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadCountProvider).value ?? 0;
    final user = ref.watch(currentUserProvider);
    return IconButton(
      tooltip: context.l10n.notifications,
      onPressed: user == null
          ? null
          : () => context.push(RoutePaths.notificationsFor(RoutePaths.areaOf(user))),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '99+' : '$count'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

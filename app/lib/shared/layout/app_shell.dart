import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
import '../../constants/roles.dart';
import '../../localization/l10n.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/realtime_providers.dart';
import '../../router/nav_items.dart';
import '../../router/route_paths.dart';
import '../widgets/feedback.dart';
import 'side_menu.dart';

/// Role shell: side menu on wide screens (≥ 900px), bottom navigation on
/// phones. Also shows live notification banners.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.area, required this.location, required this.child});

  final AppArea area;
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return child;
    ref.watch(unreadCountProvider);
    ref.listenRealtime((event) {
      final n = event.notification;
      if (n == null) return;
      final messenger = scaffoldMessengerKey.currentState;
      final l = context.l10n;
      messenger?.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          content: Row(
            children: [
              const Icon(Icons.notifications_active, color: Color(0xFFE9CF85)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (n.body.isNotEmpty) Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          action: n.isOrderRelated
              ? SnackBarAction(
                  label: l.view,
                  onPressed: () => GoRouter.of(context).go(RoutePaths.orderDetail(area, n.relatedId!)),
                )
              : null,
        ),
      );
    });

    final items = navItemsFor(area, user);
    final selected = selectedNavIndex(items, location);
    final cartCount = area == AppArea.technician ? ref.watch(technicianCartProvider).linesCount : 0;
    final badges = <String, int>{
      if (cartCount > 0) RoutePaths.technicianCart: cartCount,
    };
    final width = MediaQuery.sizeOf(context).width;

    if (width >= Breakpoints.wide) {
      return Scaffold(
        body: Row(
          children: [
            SideMenu(
              items: items,
              selectedIndex: selected,
              extended: width >= Breakpoints.extended,
              badges: badges,
              user: user,
              onSelect: (i) => context.go(items[i].path),
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: _BottomNav(
        items: items,
        selectedIndex: selected,
        badges: badges,
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.items, required this.selectedIndex, required this.badges});

  static const _maxVisible = 5;

  final List<NavItem> items;
  final int selectedIndex;
  final Map<String, int> badges;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (items.length < 2) return const SizedBox.shrink();
    final overflow = items.length > _maxVisible;
    final visible = overflow ? items.take(_maxVisible - 1).toList() : items;
    final moreSelected = overflow && selectedIndex >= visible.length;
    final current = moreSelected ? visible.length : (selectedIndex < 0 ? 0 : selectedIndex);

    Widget icon(NavItem item, IconData data) {
      final count = badges[item.path] ?? 0;
      return Badge(isLabelVisible: count > 0, label: Text('$count'), child: Icon(data));
    }

    return NavigationBar(
      selectedIndex: current,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (i) {
        if (overflow && i == visible.length) {
          _showMore(context, items.skip(visible.length).toList());
        } else {
          context.go(visible[i].path);
        }
      },
      destinations: [
        for (final item in visible)
          NavigationDestination(
            icon: icon(item, item.icon),
            selectedIcon: icon(item, item.selectedIcon),
            label: item.label(l),
          ),
        if (overflow)
          NavigationDestination(icon: const Icon(Icons.apps), label: l.more),
      ],
    );
  }

  void _showMore(BuildContext context, List<NavItem> rest) {
    final l = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          children: [
            for (final item in rest)
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.pop(sheet);
                  context.go(item.path);
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.icon, size: 30, color: const Color(0xFFC8A24A)),
                    const SizedBox(height: 6),
                    Text(item.label(l), textAlign: TextAlign.center),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

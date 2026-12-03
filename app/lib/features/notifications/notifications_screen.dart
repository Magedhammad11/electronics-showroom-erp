import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../constants/roles.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/app_notification.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/realtime_providers.dart';
import '../../providers/repository_providers.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/paged_list_view.dart';

/// Notifications list: all / unread, mark read, mark all read, live updates.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key, required this.area});

  final AppArea area;

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _controller = PagedListController();
  final _readLocally = <int>{};
  bool _unreadOnly = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _open(AppNotification n) async {
    if (!n.isRead && !_readLocally.contains(n.id)) {
      setState(() => _readLocally.add(n.id));
      try {
        await ref.read(unreadCountProvider.notifier).markRead(n.id);
      } catch (_) {}
    }
    if (!mounted) return;
    if (n.isOrderRelated) context.push(RoutePaths.orderDetail(widget.area, n.relatedId!));
  }

  Future<void> _markAll() async {
    try {
      await ref.read(unreadCountProvider.notifier).markAllRead();
      _readLocally.clear();
      _controller.refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final repo = ref.read(notificationRepositoryProvider);
    ref.listenRealtime((e) {
      if (e.isNotification) _controller.refresh();
    });
    return AppPage(
      title: l.notifications,
      showBell: false,
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.goldLight),
          onPressed: _markAll,
          icon: const Icon(Icons.done_all),
          label: Text(l.markAllRead),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l.all)),
                ButtonSegment(value: true, label: Text(l.unread)),
              ],
              selected: {_unreadOnly},
              onSelectionChanged: (s) => setState(() => _unreadOnly = s.first),
            ),
          ),
          Expanded(
            child: PagedListView<AppNotification>(
              controller: _controller,
              filterKey: _unreadOnly,
              emptyMessage: l.noNotifications,
              fetch: (page) => repo.list(page: page, unreadOnly: _unreadOnly),
              itemBuilder: (context, n) {
                final read = n.isRead || _readLocally.contains(n.id);
                return ContentWidth(
                  maxWidth: 820,
                  child: Card(
                    color: read ? null : AppColors.gold.withValues(alpha: .08),
                    child: ListTile(
                      onTap: () => _open(n),
                      leading: CircleAvatar(
                        backgroundColor: read ? null : AppColors.gold,
                        child: Icon(
                          n.isOrderRelated ? Icons.receipt_long : Icons.notifications,
                          color: read ? null : AppColors.navyDark,
                        ),
                      ),
                      title: Text(n.title, style: TextStyle(fontWeight: read ? FontWeight.w500 : FontWeight.w800)),
                      subtitle: Text('${n.body}\n${f.dateTime(n.createdAt)}'),
                      isThreeLine: true,
                      trailing: read
                          ? null
                          : IconButton(
                              tooltip: l.markRead,
                              icon: const Icon(Icons.mark_email_read_outlined),
                              onPressed: () async {
                                setState(() => _readLocally.add(n.id));
                                try {
                                  await ref.read(unreadCountProvider.notifier).markRead(n.id);
                                } catch (e) {
                                  if (context.mounted) showErrorSnack(context, e);
                                }
                              },
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

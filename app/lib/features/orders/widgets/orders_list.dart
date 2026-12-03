import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../constants/roles.dart';
import '../../../localization/l10n.dart';
import '../../../models/order.dart';
import '../../../providers/realtime_providers.dart';
import '../../../providers/repository_providers.dart';
import '../../../repositories/order_repository.dart';
import '../../../router/route_paths.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/inputs.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../order_providers.dart';
import 'order_card.dart';
import 'order_tab_label.dart';

/// Tabbed, searchable, live-refreshing order list (used by all roles; the
/// backend scopes results to the user).
class OrdersListPage extends ConsumerStatefulWidget {
  const OrdersListPage({
    super.key,
    required this.title,
    required this.tabs,
    required this.area,
    this.showDateFilter = false,
    this.showTechnician = true,
    this.floatingActionButton,
  });

  final String title;
  final List<OrderTab> tabs;
  final AppArea area;
  final bool showDateFilter;
  final bool showTechnician;
  final Widget? floatingActionButton;

  @override
  ConsumerState<OrdersListPage> createState() => _OrdersListPageState();
}

class _OrdersListPageState extends ConsumerState<OrdersListPage> {
  String _search = '';
  DateTimeRange? _range;
  final _controllers = <String, PagedListController>{};

  PagedListController _controllerFor(String key) => _controllers.putIfAbsent(key, PagedListController.new);

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    ref.listenRealtime((event) {
      if (event.isOrderEvent) {
        for (final c in _controllers.values) {
          c.refresh();
        }
      }
    });
    final repo = ref.read(orderRepositoryProvider);

    return DefaultTabController(
      length: widget.tabs.length,
      child: AppPage(
        title: widget.title,
        floatingActionButton: widget.floatingActionButton,
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: const Color(0xFFE9CF85),
          unselectedLabelColor: const Color(0xCCFFFFFF),
          indicatorColor: const Color(0xFFC8A24A),
          tabs: [for (final t in widget.tabs) Tab(text: orderTabLabel(l, t.key))],
        ),
        body: Column(
          children: [
            FilterBar(
              children: [
                SizedBox(
                  width: 360,
                  child: SearchField(hint: l.searchOrders, onChanged: (v) => setState(() => _search = v)),
                ),
                if (widget.showDateFilter)
                  DateRangeButton(range: _range, onChanged: (r) => setState(() => _range = r)),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final tab in widget.tabs)
                    PagedListView<Order>(
                      controller: _controllerFor(tab.key),
                      filterKey: Object.hash(_search, _range),
                      emptyMessage: l.noOrders,
                      fetch: (page) => repo.list(
                        page: page,
                        filter: OrderFilter(
                          statuses: tab.statuses,
                          search: _search,
                          from: _range?.start,
                          to: _range?.end,
                        ),
                      ),
                      itemBuilder: (context, order) => ContentWidth(
                        maxWidth: 960,
                        child: OrderCard(
                          order: order,
                          showTechnician: widget.showTechnician,
                          onTap: () => context.push(RoutePaths.orderDetail(widget.area, order.id)),
                        ),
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

import 'package:material_ui/material_ui.dart';

import '../../network/pagination.dart';
import 'state_views.dart';

/// Lets a parent ask a [PagedListView] to reload (e.g. on a realtime event).
class PagedListController extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Infinite-scroll list over a paginated endpoint (`meta` aware), with
/// pull-to-refresh. Reloads when [filterKey] changes.
class PagedListView<T> extends StatefulWidget {
  const PagedListView({
    super.key,
    required this.fetch,
    required this.itemBuilder,
    this.filterKey,
    this.controller,
    this.emptyMessage,
    this.padding = const EdgeInsets.fromLTRB(12, 8, 12, 88),
    this.gridDelegate,
    this.separator = 8,
    this.header,
  });

  final Future<Paginated<T>> Function(int page) fetch;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Object? filterKey;
  final PagedListController? controller;
  final String? emptyMessage;
  final EdgeInsets padding;
  final SliverGridDelegate? gridDelegate;
  final double separator;
  final Widget? header;

  @override
  State<PagedListView<T>> createState() => _PagedListViewState<T>();
}

class _PagedListViewState<T> extends State<PagedListView<T>> {
  final _scroll = ScrollController();
  final _items = <T>[];
  PaginationMeta? _meta;
  Object? _error;
  bool _loading = false;
  bool _loadingMore = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    widget.controller?.addListener(_reload);
    _loading = true;
    _fetchFirstPage(++_generation);
  }

  @override
  void didUpdateWidget(covariant PagedListView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_reload);
      widget.controller?.addListener(_reload);
    }
    if (oldWidget.filterKey != widget.filterKey) _reload();
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_reload);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final gen = ++_generation;
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    await _fetchFirstPage(gen);
  }

  Future<void> _fetchFirstPage(int gen) async {
    try {
      final page = await widget.fetch(1);
      if (!mounted || gen != _generation) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.items);
        _meta = page.meta;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final meta = _meta;
    if (meta == null || !meta.hasMore || _loadingMore || _loading) return;
    final gen = _generation;
    setState(() => _loadingMore = true);
    try {
      final page = await widget.fetch(meta.nextPage);
      if (!mounted || gen != _generation) return;
      setState(() {
        _items.addAll(page.items);
        _meta = page.meta;
      });
    } catch (_) {
      // Keep existing items; user can scroll again to retry.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 400) _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.header;
    Widget body;
    if (_loading && _items.isEmpty) {
      body = const SliverFillRemaining(hasScrollBody: false, child: LoadingView());
    } else if (_error != null && _items.isEmpty) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorView(error: _error, onRetry: _reload),
      );
    } else if (_items.isEmpty) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyView(message: widget.emptyMessage),
      );
    } else if (widget.gridDelegate != null) {
      body = SliverGrid(
        gridDelegate: widget.gridDelegate!,
        delegate: SliverChildBuilderDelegate(
          (context, i) => widget.itemBuilder(context, _items[i]),
          childCount: _items.length,
        ),
      );
    } else {
      body = SliverList.separated(
        itemCount: _items.length,
        separatorBuilder: (_, _) => SizedBox(height: widget.separator),
        itemBuilder: (context, i) => widget.itemBuilder(context, _items[i]),
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (header != null) SliverToBoxAdapter(child: header),
          SliverPadding(padding: widget.padding, sliver: body),
          if (_loadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(bottom: 96),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}

import '../core/utils/json_utils.dart';

/// `meta` of paginated list responses.
class PaginationMeta {
  const PaginationMeta({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  factory PaginationMeta.fromJson(Json json) => PaginationMeta(
    currentPage: asInt(json['current_page'], 1),
    lastPage: asInt(json['last_page'], 1),
    perPage: asInt(json['per_page'], 20),
    total: asInt(json['total']),
  );

  /// A non-paginated list treated as a single page.
  factory PaginationMeta.single(int count) =>
      PaginationMeta(currentPage: 1, lastPage: 1, perPage: count, total: count);

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
  int get nextPage => currentPage + 1;
}

class Paginated<T> {
  const Paginated({required this.items, required this.meta});

  final List<T> items;
  final PaginationMeta meta;

  bool get hasMore => meta.hasMore;
}

/// Query helper for list endpoints (`page`, `per_page`, `search` + filters).
Map<String, dynamic> listQuery({
  int page = 1,
  int perPage = 20,
  String? search,
  Map<String, Object?> filters = const {},
}) {
  return compactJson({
    'page': page,
    'per_page': perPage.clamp(1, 100),
    'search': search,
    ...filters,
  });
}

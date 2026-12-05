import 'package:hamrospace/core/utils/json_helpers.dart';

/// Backend page shape: { content, page, size, totalElements, totalPages, hasNext, hasPrevious }.
class PageResult<T> {
  const PageResult({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrevious,
  });

  final List<T> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool hasNext;
  final bool hasPrevious;

  factory PageResult.fromJson(Object? raw, T Function(Json json) parseItem) {
    final json = asJson(raw);
    return PageResult<T>(
      items: asList(json['content'], parseItem),
      page: asInt(json['page']) ?? 0,
      size: asInt(json['size']) ?? 0,
      totalElements: asInt(json['totalElements']) ?? 0,
      totalPages: asInt(json['totalPages']) ?? 0,
      hasNext: json['hasNext'] == true,
      hasPrevious: json['hasPrevious'] == true,
    );
  }
}

/// Query params for `PaginationRequest`. `pageNumber` is 0-based, `pageSize` 1..50.
class PageRequest {
  const PageRequest({this.page = 0, this.size = 10, this.sortBy, this.sortDirection});

  final int page;
  final int size;
  final String? sortBy;
  final String? sortDirection; // ASC | DESC

  Map<String, dynamic> toQuery() => {
        'pageNumber': page,
        'pageSize': size.clamp(1, 50),
        if (sortBy != null) 'sortBy': sortBy,
        if (sortDirection != null) 'sortDirection': sortDirection,
      };
}

import 'package:meta/meta.dart';

import 'base_result.dart';
import 'openfin_error.dart';
import 'result_action_type.dart';
import 'result_status.dart';

/// Generic collection [BaseResult] carrying an unmodifiable list of [items]
/// alongside optional pagination metadata ([totalCount], [page], [pageSize],
/// and [hasMore]).
@immutable
final class CollectionResult<T> extends BaseResult {
  /// Creates a [CollectionResult] whose [items] are defensively wrapped in an
  /// unmodifiable list view so callers cannot mutate service payloads in place.
  CollectionResult({
    required super.status,
    required super.actionType,
    required Iterable<T> items,
    this.totalCount,
    this.page,
    this.pageSize,
    this.hasMore = false,
    super.error,
  }) : items = List<T>.unmodifiable(items);

  /// Creates a successful [CollectionResult] containing an unmodifiable copy of
  /// [items] and optional pagination metadata.
  factory CollectionResult.success({
    required ResultActionType actionType,
    required Iterable<T> items,
    ResultStatus status = ResultStatus.success,
    int? totalCount,
    int? page,
    int? pageSize,
    bool hasMore = false,
    OpenfinError? error,
  }) {
    return CollectionResult<T>(
      status: status,
      actionType: actionType,
      items: items,
      totalCount: totalCount,
      page: page,
      pageSize: pageSize,
      hasMore: hasMore,
      error: error,
    );
  }

  /// Creates a failed [CollectionResult] with an empty unmodifiable [items]
  /// list and a structured [error].
  factory CollectionResult.failure({
    required ResultActionType actionType,
    required OpenfinError error,
    ResultStatus status = ResultStatus.failure,
  }) {
    return CollectionResult<T>(
      status: status,
      actionType: actionType,
      items: const <Never>[],
      error: error,
    );
  }

  /// Unmodifiable list of returned domain items (always empty on failure).
  final List<T> items;

  /// Optional total number of matching items across all pages.
  final int? totalCount;

  /// Optional 1-based page index corresponding to [items].
  final int? page;

  /// Optional maximum number of items requested per page.
  final int? pageSize;

  /// Indicates whether additional pages remain available after [items].
  final bool hasMore;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! CollectionResult<T> ||
        other.status != status ||
        other.actionType != actionType ||
        other.totalCount != totalCount ||
        other.page != page ||
        other.pageSize != pageSize ||
        other.hasMore != hasMore ||
        other.error != error ||
        other.items.length != items.length) {
      return false;
    }

    for (int itemIndex = 0; itemIndex < items.length; itemIndex++) {
      if (other.items[itemIndex] != items[itemIndex]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    status,
    actionType,
    Object.hashAll(items),
    totalCount,
    page,
    pageSize,
    hasMore,
    error,
  );

  @override
  String toString() {
    return 'CollectionResult<$T>('
        'status: $status, '
        'actionType: $actionType, '
        'itemCount: ${items.length}, '
        'totalCount: $totalCount, '
        'page: $page, '
        'pageSize: $pageSize, '
        'hasMore: $hasMore, '
        'error: $error'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import 'base_request.dart';
import 'sort_order.dart';

/// Abstract request contract for paginated list operations across connectors
/// and domain services.
@immutable
abstract base class PaginatedRequest extends BaseRequest {
  /// Creates a [PaginatedRequest] with 1-based [page], [pageSize], optional
  /// [sortBy] field name, and [sortOrder].
  const PaginatedRequest({
    super.actionType = ResultActionType.fetch,
    this.page = defaultPage,
    this.pageSize = defaultPageSize,
    this.sortBy,
    this.sortOrder = SortOrder.ascending,
    super.correlationId,
    super.serverId,
  });

  /// Default 1-based page index when callers omit [page].
  static const int defaultPage = 1;

  /// Default maximum number of items returned per page.
  static const int defaultPageSize = 25;

  /// 1-based page number requested by the caller.
  final int page;

  /// Maximum number of items requested for this page.
  final int pageSize;

  /// Optional domain field identifier used to sort the returned collection.
  final String? sortBy;

  /// Direction applied when sorting by [sortBy].
  final SortOrder sortOrder;

  /// Returns `true` when both [page] and [pageSize] are strictly positive
  /// integers (`>= 1`).
  bool get hasValidPagination => page >= 1 && pageSize >= 1;
}

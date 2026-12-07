import 'package:openfin_core/openfin_core.dart';

/// Concrete [PaginatedRequest] test subclass used to exercise pagination
/// defaults and validation helpers in unit tests.
final class SamplePaginatedRequest extends PaginatedRequest {
  /// Creates a [SamplePaginatedRequest].
  const SamplePaginatedRequest({
    super.page,
    super.pageSize,
    super.sortBy,
    super.sortOrder,
    super.correlationId,
    super.serverId,
  });
}

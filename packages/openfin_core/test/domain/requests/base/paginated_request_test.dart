import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/sample_paginated_request.dart';

void main() {
  group('PaginatedRequestTest', () {
    // Context: A PaginatedRequest is constructed with default positive page and pageSize values.
    // Expected result: Default values are applied and hasValidPagination returns true.
    test('hasValidPagination_positivePageAndPageSize_returnsTrue', () {
      const SamplePaginatedRequest paginatedRequest = SamplePaginatedRequest(
        sortBy: 'title',
        sortOrder: SortOrder.descending,
        correlationId: 'trace-001',
        serverId: 'jellyfin-primary',
      );

      expect(paginatedRequest.actionType, ResultActionType.fetch);
      expect(paginatedRequest.page, PaginatedRequest.defaultPage);
      expect(paginatedRequest.pageSize, PaginatedRequest.defaultPageSize);
      expect(paginatedRequest.sortBy, 'title');
      expect(paginatedRequest.sortOrder, SortOrder.descending);
      expect(paginatedRequest.correlationId, 'trace-001');
      expect(paginatedRequest.serverId, 'jellyfin-primary');
      expect(paginatedRequest.hasValidPagination, isTrue);
    });

    // Context: A PaginatedRequest is created with page set to 0.
    // Expected result: hasValidPagination returns false because pages are 1-based.
    test('hasValidPagination_zeroPage_returnsFalse', () {
      const SamplePaginatedRequest zeroPageRequest = SamplePaginatedRequest(
        page: 0,
      );

      expect(zeroPageRequest.hasValidPagination, isFalse);
    });

    // Context: A PaginatedRequest is created with zero or negative pageSize values.
    // Expected result: hasValidPagination returns false for non-positive pageSize inputs.
    test('hasValidPagination_nonPositivePageSize_returnsFalse', () {
      const SamplePaginatedRequest zeroSizeRequest = SamplePaginatedRequest(
        pageSize: 0,
      );
      const SamplePaginatedRequest negativeSizeRequest = SamplePaginatedRequest(
        pageSize: -10,
      );

      expect(zeroSizeRequest.hasValidPagination, isFalse);
      expect(negativeSizeRequest.hasValidPagination, isFalse);
    });
  });
}

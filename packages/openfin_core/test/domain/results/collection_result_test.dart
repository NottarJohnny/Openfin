import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('CollectionResultTest', () {
    // Context: A CollectionResult is created with a mutable source list and pagination metadata.
    // Expected result: Returned items are defensively unmodifiable and pagination fields are preserved.
    test('success_returnsUnmodifiableItemsAndPaginationMetadata', () {
      final List<String> mutableSourceItems = <String>['alpha', 'beta'];

      final CollectionResult<String> collectionResult =
          CollectionResult<String>.success(
            actionType: ResultActionType.fetch,
            items: mutableSourceItems,
            totalCount: 10,
            page: 1,
            pageSize: 2,
            hasMore: true,
          );

      mutableSourceItems.add('gamma');

      expect(collectionResult.status, ResultStatus.success);
      expect(collectionResult.actionType, ResultActionType.fetch);
      expect(collectionResult.isSuccess, isTrue);
      expect(collectionResult.isFailure, isFalse);
      expect(collectionResult.hasError, isFalse);
      expect(collectionResult.items, <String>['alpha', 'beta']);
      expect(collectionResult.totalCount, 10);
      expect(collectionResult.page, 1);
      expect(collectionResult.pageSize, 2);
      expect(collectionResult.hasMore, isTrue);
      expect(() => collectionResult.items.add('delta'), throwsUnsupportedError);
    });

    // Context: A CollectionResult is created via failure with offline status.
    // Expected result: Status is offline, items list is empty and unmodifiable, and error is set.
    test('failure_offlineStatus_returnsEmptyUnmodifiableItems', () {
      const OpenfinError offlineError = OpenfinError(
        code: OpenfinErrorCodes.unexpected,
        localizationKey: OpenfinErrorLocalizationKeys.unexpected,
        technicalMessage: 'Server is unreachable.',
      );

      final CollectionResult<String> offlineResult =
          CollectionResult<String>.failure(
            actionType: ResultActionType.fetch,
            status: ResultStatus.offline,
            error: offlineError,
          );

      expect(offlineResult.status, ResultStatus.offline);
      expect(offlineResult.actionType, ResultActionType.fetch);
      expect(offlineResult.isSuccess, isFalse);
      expect(offlineResult.isFailure, isTrue);
      expect(offlineResult.hasError, isTrue);
      expect(offlineResult.error, offlineError);
      expect(offlineResult.items, isEmpty);
      expect(offlineResult.hasMore, isFalse);
      expect(() => offlineResult.items.add('item'), throwsUnsupportedError);
    });

    // Context: Two CollectionResult instances contain the same ordered elements and metadata.
    // Expected result: Value equality and hashCode match across both instances.
    test('equality_identicalItemsAndMetadata_matchesValueAndHashCode', () {
      final CollectionResult<int> firstResult = CollectionResult<int>.success(
        actionType: ResultActionType.fetch,
        items: const <int>[1, 2, 3],
        totalCount: 3,
        page: 1,
        pageSize: 25,
      );
      final CollectionResult<int> secondResult = CollectionResult<int>.success(
        actionType: ResultActionType.fetch,
        items: const <int>[1, 2, 3],
        totalCount: 3,
        page: 1,
        pageSize: 25,
      );

      expect(firstResult, equals(secondResult));
      expect(firstResult.hashCode, equals(secondResult.hashCode));
    });
  });
}

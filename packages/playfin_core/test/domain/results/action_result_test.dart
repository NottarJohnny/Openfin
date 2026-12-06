import 'package:playfin_core/playfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('ActionResultTest', () {
    // Context: An ActionResult is created using the success factory for a delete operation.
    // Expected result: Status is success, isSuccess is true, isFailure is false, and error is null.
    test('success_returnsSuccessStatusWithoutError', () {
      const ActionResult actionResult = ActionResult.success(
        actionType: ResultActionType.delete,
      );

      expect(actionResult.status, ResultStatus.success);
      expect(actionResult.actionType, ResultActionType.delete);
      expect(actionResult.isSuccess, isTrue);
      expect(actionResult.isFailure, isFalse);
      expect(actionResult.hasError, isFalse);
      expect(actionResult.error, isNull);
    });

    // Context: An ActionResult is created using the failure factory with a structured PlayfinError.
    // Expected result: Status is failure, isFailure and hasError are true, and error matches input.
    test('failure_returnsFailureStatusWithError', () {
      const PlayfinError expectedError = PlayfinError(
        code: PlayfinErrorCodes.unexpected,
        localizationKey: PlayfinErrorLocalizationKeys.unexpected,
        technicalMessage: 'Unable to execute command.',
      );

      const ActionResult actionResult = ActionResult.failure(
        actionType: ResultActionType.command,
        error: expectedError,
      );

      expect(actionResult.status, ResultStatus.failure);
      expect(actionResult.actionType, ResultActionType.command);
      expect(actionResult.isSuccess, isFalse);
      expect(actionResult.isFailure, isTrue);
      expect(actionResult.hasError, isTrue);
      expect(actionResult.error, expectedError);
    });

    // Context: An ActionResult is created with partialSuccess status.
    // Expected result: Status helper treats partialSuccess as successful without an error payload.
    test('success_partialSuccessStatus_reportsIsSuccessTrue', () {
      const ActionResult partialActionResult = ActionResult.success(
        actionType: ResultActionType.update,
        status: ResultStatus.partialSuccess,
      );

      expect(partialActionResult.status, ResultStatus.partialSuccess);
      expect(partialActionResult.isSuccess, isTrue);
      expect(partialActionResult.isFailure, isFalse);
      expect(partialActionResult.hasError, isFalse);
    });

    // Context: Two ActionResult instances are constructed with identical fields.
    // Expected result: Value equality and hashCode match across both instances.
    test('equality_identicalFields_matchesValueAndHashCode', () {
      const ActionResult firstResult = ActionResult.success(
        actionType: ResultActionType.authenticate,
      );
      const ActionResult secondResult = ActionResult.success(
        actionType: ResultActionType.authenticate,
      );

      expect(firstResult, equals(secondResult));
      expect(firstResult.hashCode, equals(secondResult.hashCode));
    });
  });
}

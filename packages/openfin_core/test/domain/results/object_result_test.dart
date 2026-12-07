import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('ObjectResultTest', () {
    // Context: An ObjectResult is constructed with a valid BootstrapGreeting payload via success.
    // Expected result: Data matches the payload, status is success, and error is absent.
    test('success_returnsDataAndSuccessStatus', () {
      const BootstrapGreeting expectedGreeting = BootstrapGreeting(
        applicationName: 'Openfin',
        resolvedLocaleCode: 'en',
        isFallbackLocale: false,
        corePackageName: 'openfin_core',
      );

      const ObjectResult<BootstrapGreeting> greetingResult =
          ObjectResult<BootstrapGreeting>.success(
            actionType: ResultActionType.fetch,
            data: expectedGreeting,
          );

      expect(greetingResult.status, ResultStatus.success);
      expect(greetingResult.actionType, ResultActionType.fetch);
      expect(greetingResult.isSuccess, isTrue);
      expect(greetingResult.isFailure, isFalse);
      expect(greetingResult.hasError, isFalse);
      expect(greetingResult.data, expectedGreeting);
      expect(greetingResult.error, isNull);
    });

    // Context: An ObjectResult is constructed with validationError status and a OpenfinError.
    // Expected result: Data is null, status is validationError, and error details are preserved.
    test('failure_validationError_returnsNullDataAndError', () {
      const OpenfinError validationError = OpenfinError(
        code: OpenfinErrorCodes.invalidLocaleCode,
        localizationKey: OpenfinErrorLocalizationKeys.invalidLocaleCode,
        technicalMessage: 'Locale tag cannot be empty.',
      );

      const ObjectResult<BootstrapGreeting> failedResult =
          ObjectResult<BootstrapGreeting>.failure(
            actionType: ResultActionType.fetch,
            status: ResultStatus.validationError,
            error: validationError,
          );

      expect(failedResult.status, ResultStatus.validationError);
      expect(failedResult.actionType, ResultActionType.fetch);
      expect(failedResult.isSuccess, isFalse);
      expect(failedResult.isFailure, isTrue);
      expect(failedResult.hasError, isTrue);
      expect(failedResult.data, isNull);
      expect(failedResult.error, validationError);
    });

    // Context: Two ObjectResult instances wrap identical data and status metadata.
    // Expected result: Value equality and hashCode are equal.
    test('equality_identicalPayload_matchesValueAndHashCode', () {
      const ObjectResult<String> firstResult = ObjectResult<String>.success(
        actionType: ResultActionType.create,
        data: 'openfin',
      );
      const ObjectResult<String> secondResult = ObjectResult<String>.success(
        actionType: ResultActionType.create,
        data: 'openfin',
      );

      expect(firstResult, equals(secondResult));
      expect(firstResult.hashCode, equals(secondResult.hashCode));
    });
  });
}

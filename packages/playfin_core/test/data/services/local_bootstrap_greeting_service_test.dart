import 'package:playfin_core/playfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('LocalBootstrapGreetingServiceTest', () {
    const LocalBootstrapGreetingService greetingService =
        LocalBootstrapGreetingService();

    // Context: A greeting is requested for the supported English locale tag (`en`).
    // Expected result: Returns a successful ObjectResult with resolvedLocaleCode 'en' and isFallbackLocale false.
    test('getBootstrapGreeting_englishLocale_returnsEnglishGreeting', () async {
      final ObjectResult<BootstrapGreeting> greetingResult =
          await greetingService.getBootstrapGreeting(
            const GetBootstrapGreetingRequest(localeCode: 'en'),
          );

      expect(greetingResult.isSuccess, isTrue);
      expect(greetingResult.status, ResultStatus.success);
      expect(greetingResult.actionType, ResultActionType.fetch);
      expect(greetingResult.error, isNull);
      expect(
        greetingResult.data,
        const BootstrapGreeting(
          applicationName:
              LocalBootstrapGreetingService.canonicalApplicationName,
          resolvedLocaleCode: 'en',
          isFallbackLocale: false,
          corePackageName: LocalBootstrapGreetingService.corePackageIdentifier,
        ),
      );
    });

    // Context: A greeting is requested using a regional French locale tag (`fr_CA` and `FR-fr`).
    // Expected result: Normalizes to primary language code 'fr' with isFallbackLocale set to false.
    test(
      'getBootstrapGreeting_frenchRegionalLocale_returnsFrenchGreeting',
      () async {
        final ObjectResult<BootstrapGreeting> canadianFrenchResult =
            await greetingService.getBootstrapGreeting(
              const GetBootstrapGreetingRequest(localeCode: 'fr_CA'),
            );
        final ObjectResult<BootstrapGreeting> franceFrenchResult =
            await greetingService.getBootstrapGreeting(
              const GetBootstrapGreetingRequest(localeCode: 'FR-fr'),
            );

        expect(canadianFrenchResult.isSuccess, isTrue);
        expect(canadianFrenchResult.data?.resolvedLocaleCode, 'fr');
        expect(canadianFrenchResult.data?.isFallbackLocale, isFalse);

        expect(franceFrenchResult.isSuccess, isTrue);
        expect(franceFrenchResult.data?.resolvedLocaleCode, 'fr');
        expect(franceFrenchResult.data?.isFallbackLocale, isFalse);
      },
    );

    // Context: A greeting is requested for an unsupported locale tag (`de-DE`).
    // Expected result: Falls back cleanly to English ('en') and marks isFallbackLocale true.
    test('getBootstrapGreeting_unsupportedLocale_fallsBackToEnglish', () async {
      final ObjectResult<BootstrapGreeting> fallbackResult =
          await greetingService.getBootstrapGreeting(
            const GetBootstrapGreetingRequest(localeCode: 'de-DE'),
          );

      expect(fallbackResult.isSuccess, isTrue);
      expect(fallbackResult.status, ResultStatus.success);
      expect(fallbackResult.data?.resolvedLocaleCode, 'en');
      expect(fallbackResult.data?.isFallbackLocale, isTrue);
    });

    // Context: A greeting is requested with a blank or separator-only locale tag.
    // Expected result: Returns a validationError ObjectResult with invalidLocaleCode and null data.
    test('getBootstrapGreeting_blankLocale_returnsValidationError', () async {
      final ObjectResult<BootstrapGreeting> whitespaceResult =
          await greetingService.getBootstrapGreeting(
            const GetBootstrapGreetingRequest(localeCode: '   '),
          );
      final ObjectResult<BootstrapGreeting> malformedSeparatorResult =
          await greetingService.getBootstrapGreeting(
            const GetBootstrapGreetingRequest(localeCode: '-US'),
          );

      expect(whitespaceResult.isFailure, isTrue);
      expect(whitespaceResult.status, ResultStatus.validationError);
      expect(whitespaceResult.data, isNull);
      expect(whitespaceResult.error?.code, PlayfinErrorCodes.invalidLocaleCode);
      expect(
        whitespaceResult.error?.localizationKey,
        PlayfinErrorLocalizationKeys.invalidLocaleCode,
      );

      expect(malformedSeparatorResult.isFailure, isTrue);
      expect(malformedSeparatorResult.status, ResultStatus.validationError);
      expect(malformedSeparatorResult.data, isNull);
      expect(
        malformedSeparatorResult.error?.code,
        PlayfinErrorCodes.invalidLocaleCode,
      );
    });
  });
}

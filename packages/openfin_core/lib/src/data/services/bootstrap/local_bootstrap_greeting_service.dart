import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/bootstrap/bootstrap_greeting.dart';
import '../../../domain/requests/bootstrap/get_bootstrap_greeting_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/bootstrap/bootstrap_greeting_service.dart';

/// Pure-Dart offline implementation of [BootstrapGreetingService].
///
/// Normalizes incoming locale tags (`en`, `fr`, `fr_CA`, `en-GB`, etc.) to one
/// of Openfin's supported language codes and transparently falls back to
/// English (`en`) for unsupported locales.
final class LocalBootstrapGreetingService implements BootstrapGreetingService {
  /// Creates a [LocalBootstrapGreetingService].
  const LocalBootstrapGreetingService();

  /// Canonical application display name returned in every greeting payload.
  static const String canonicalApplicationName = 'Openfin';

  /// Identifier of the core package fulfilling the greeting contract.
  static const String corePackageIdentifier = 'openfin_core';

  /// Fallback language code applied whenever a device locale is unsupported.
  static const String fallbackLocaleCode = 'en';

  /// Supported primary ISO-639 language codes from day one.
  static const Set<String> supportedLanguageCodes = <String>{'en', 'fr'};

  /// Regular expression matching standard BCP-47 hyphen or POSIX underscore
  /// locale separators (for example, `fr-CA` or `en_US`).
  static final RegExp _localeSeparatorPattern = RegExp(r'[-_]');

  @override
  Future<ObjectResult<BootstrapGreeting>> getBootstrapGreeting(
    GetBootstrapGreetingRequest request,
  ) async {
    final String trimmedLocaleCode = request.localeCode.trim();

    // Reject empty or whitespace-only locale strings explicitly so callers
    // receive a structured validation error rather than silently defaulting on
    // malformed input.
    if (trimmedLocaleCode.isEmpty) {
      return ObjectResult<BootstrapGreeting>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidLocaleCode,
          localizationKey: OpenfinErrorLocalizationKeys.invalidLocaleCode,
          technicalMessage:
              'GetBootstrapGreetingRequest.localeCode must not be blank.',
        ),
      );
    }

    // Extract the primary language subtag from regional tags such as `fr_CA` or
    // `en-GB` by splitting on `-` or `_` and normalizing to lowercase.
    final List<String> localeSegments = trimmedLocaleCode.toLowerCase().split(
      _localeSeparatorPattern,
    );
    final String primaryLanguageCode = localeSegments.first;

    if (primaryLanguageCode.isEmpty) {
      return ObjectResult<BootstrapGreeting>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: OpenfinError(
          code: OpenfinErrorCodes.invalidLocaleCode,
          localizationKey: OpenfinErrorLocalizationKeys.invalidLocaleCode,
          technicalMessage:
              'Unable to extract a valid language subtag from '
              '"${request.localeCode}".',
        ),
      );
    }

    // Resolve against Openfin's supported language catalog; unsupported device
    // languages (for example, `de`, `es`, `ja`) fall back cleanly to English
    // while flagging `isFallbackLocale: true` so the UI can inform the user.
    final bool isSupportedLanguage = supportedLanguageCodes.contains(
      primaryLanguageCode,
    );
    final String resolvedLocaleCode = isSupportedLanguage
        ? primaryLanguageCode
        : fallbackLocaleCode;

    final BootstrapGreeting resolvedGreeting = BootstrapGreeting(
      applicationName: canonicalApplicationName,
      resolvedLocaleCode: resolvedLocaleCode,
      isFallbackLocale: !isSupportedLanguage,
      corePackageName: corePackageIdentifier,
    );

    return ObjectResult<BootstrapGreeting>.success(
      actionType: request.actionType,
      data: resolvedGreeting,
    );
  }
}

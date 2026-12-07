import 'package:openfin_core/openfin_core.dart';

import 'generated/openfin_mobile_localizations.dart';

/// Maps structured [OpenfinError.localizationKey] identifiers returned by
/// `openfin_core` into localized, user-safe strings from
/// [OpenfinMobileLocalizations].
abstract final class OpenfinErrorMessageResolver {
  /// Resolves [error] into a localized message for end-user presentation.
  ///
  /// Falls back to [OpenfinMobileLocalizations.errorUnexpected] whenever an
  /// unrecognized localization key is encountered so raw diagnostic messages
  /// are never leaked to the UI.
  static String resolve({
    required OpenfinMobileLocalizations localizations,
    required OpenfinError error,
  }) {
    return switch (error.localizationKey) {
      OpenfinErrorLocalizationKeys.invalidLocaleCode =>
        localizations.errorInvalidLocaleCode,
      OpenfinErrorLocalizationKeys.emptyThemePreferencesUpdate =>
        localizations.errorEmptyThemePreferencesUpdate,
      OpenfinErrorLocalizationKeys.invalidAccentColor =>
        localizations.errorInvalidAccentColor,
      OpenfinErrorLocalizationKeys.unexpected => localizations.errorUnexpected,
      _ => localizations.errorUnexpected,
    };
  }
}

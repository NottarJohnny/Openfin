import 'package:playfin_core/playfin_core.dart';

import 'generated/playfin_mobile_localizations.dart';

/// Maps structured [PlayfinError.localizationKey] identifiers returned by
/// `playfin_core` into localized, user-safe strings from
/// [PlayfinMobileLocalizations].
abstract final class PlayfinErrorMessageResolver {
  /// Resolves [error] into a localized message for end-user presentation.
  ///
  /// Falls back to [PlayfinMobileLocalizations.errorUnexpected] whenever an
  /// unrecognized localization key is encountered so raw diagnostic messages
  /// are never leaked to the UI.
  static String resolve({
    required PlayfinMobileLocalizations localizations,
    required PlayfinError error,
  }) {
    return switch (error.localizationKey) {
      PlayfinErrorLocalizationKeys.invalidLocaleCode =>
        localizations.errorInvalidLocaleCode,
      PlayfinErrorLocalizationKeys.emptyThemePreferencesUpdate =>
        localizations.errorEmptyThemePreferencesUpdate,
      PlayfinErrorLocalizationKeys.invalidAccentColor =>
        localizations.errorInvalidAccentColor,
      PlayfinErrorLocalizationKeys.unexpected => localizations.errorUnexpected,
      _ => localizations.errorUnexpected,
    };
  }
}

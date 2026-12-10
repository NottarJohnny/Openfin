import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_library_localizations.dart';

/// Maps structured [OpenfinError] instances returned by Jellyfin library
/// services to localized user-facing Library recovery messages.
abstract final class LibraryErrorMessageResolver {
  /// Resolves a localized explanation for [error].
  static String resolveMessage({
    required OpenfinError? error,
    required FeatureLibraryLocalizations localizations,
  }) {
    final String? localizationKey = error?.localizationKey;
    return switch (localizationKey) {
      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable =>
        localizations.libraryErrorOffline,
      OpenfinErrorLocalizationKeys.jellyfinServerTimeout =>
        localizations.libraryErrorTimeout,
      OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError =>
        localizations.libraryErrorTls,
      OpenfinErrorLocalizationKeys.jellyfinSessionExpired ||
      OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions =>
        localizations.libraryAuthExpiredMessage,
      _ => localizations.libraryErrorUnexpected,
    };
  }
}

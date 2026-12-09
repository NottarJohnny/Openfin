import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_movies_localizations.dart';

/// Maps structured [OpenfinError] instances returned by `JellyfinMoviesService`
/// to localized user-facing Movies recovery messages.
abstract final class MoviesErrorMessageResolver {
  /// Resolves a localized explanation for [error].
  static String resolveMessage({
    required OpenfinError? error,
    required FeatureMoviesLocalizations localizations,
  }) {
    final String? localizationKey = error?.localizationKey;
    return switch (localizationKey) {
      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable =>
        localizations.moviesErrorOffline,
      OpenfinErrorLocalizationKeys.jellyfinServerTimeout =>
        localizations.moviesErrorTimeout,
      OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError =>
        localizations.moviesErrorTls,
      OpenfinErrorLocalizationKeys.jellyfinSessionExpired ||
      OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions =>
        localizations.moviesAuthExpiredMessage,
      _ => localizations.moviesErrorUnexpected,
    };
  }
}

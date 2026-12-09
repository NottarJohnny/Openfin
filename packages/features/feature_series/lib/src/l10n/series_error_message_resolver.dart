import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_series_localizations.dart';

/// Maps structured [OpenfinError] instances returned by
/// `JellyfinSeriesService` to localized user-facing Series recovery messages.
abstract final class SeriesErrorMessageResolver {
  /// Resolves a localized explanation for [error].
  static String resolveMessage({
    required OpenfinError? error,
    required FeatureSeriesLocalizations localizations,
  }) {
    final String? localizationKey = error?.localizationKey;
    return switch (localizationKey) {
      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable =>
        localizations.seriesErrorOffline,
      OpenfinErrorLocalizationKeys.jellyfinServerTimeout =>
        localizations.seriesErrorTimeout,
      OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError =>
        localizations.seriesErrorTls,
      OpenfinErrorLocalizationKeys.jellyfinSessionExpired ||
      OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions =>
        localizations.seriesAuthExpiredMessage,
      _ => localizations.seriesErrorUnexpected,
    };
  }
}

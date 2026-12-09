import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_catalogue_localizations.dart';

/// Maps structured [OpenfinError] codes returned by `SeerrCatalogueService`
/// into localized, user-safe Catalogue diagnostic messages.
abstract final class CatalogueErrorMessageResolver {
  /// Resolves [error] into a localized message via [localizations].
  static String resolveMessage({
    required OpenfinError? error,
    required FeatureCatalogueLocalizations localizations,
  }) {
    if (error == null) {
      return localizations.catalogueErrorUnexpected;
    }
    return switch (error.code) {
      OpenfinErrorCodes.seerrServerUnreachable =>
        localizations.catalogueErrorOffline,
      OpenfinErrorCodes.seerrServerTimeout =>
        localizations.catalogueErrorTimeout,
      OpenfinErrorCodes.seerrTlsCertificateError =>
        localizations.catalogueErrorTls,
      OpenfinErrorCodes.seerrSessionExpired =>
        localizations.catalogueErrorUnauthorized,
      OpenfinErrorCodes.seerrInsufficientPermissions =>
        localizations.catalogueErrorForbidden,
      OpenfinErrorCodes.seerrConnectorNotConfigured =>
        localizations.catalogueErrorConnectorUnconfigured,
      _ => localizations.catalogueErrorUnexpected,
    };
  }
}

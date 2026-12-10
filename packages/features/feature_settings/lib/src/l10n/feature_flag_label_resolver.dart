import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_settings_localizations.dart';

/// Resolves localized titles, descriptions, and lifecycle badge labels for
/// registered `FeatureFlagDefinition`s displayed in Settings → Modules &
/// Feature Flags.
abstract final class FeatureFlagLabelResolver {
  /// Returns the localized title for [definition].
  static String resolveTitle({
    required FeatureSettingsLocalizations localizations,
    required FeatureFlagDefinition definition,
  }) {
    return switch (definition.titleKey) {
      'flagModuleCatalogueTitle' => localizations.flagModuleCatalogueTitle,
      'flagSectionCatalogueFiltersTitle' =>
        localizations.flagSectionCatalogueFiltersTitle,
      'flagSectionCatalogueTrendingTitle' =>
        localizations.flagSectionCatalogueTrendingTitle,
      'flagModuleMoviesTitle' => localizations.flagModuleMoviesTitle,
      'flagSectionMoviesFiltersTitle' =>
        localizations.flagSectionMoviesFiltersTitle,
      'flagModuleSeriesTitle' => localizations.flagModuleSeriesTitle,
      'flagSectionSeriesFiltersTitle' =>
        localizations.flagSectionSeriesFiltersTitle,
      'flagModuleSettingsTitle' => localizations.flagModuleSettingsTitle,
      'flagSectionSettingsDiagnosticsTitle' =>
        localizations.flagSectionSettingsDiagnosticsTitle,
      'flagSectionSettingsGlassGalleryTitle' =>
        localizations.flagSectionSettingsGlassGalleryTitle,
      'flagSettingsIntegrationJellyfinTitle' =>
        localizations.flagSettingsIntegrationJellyfinTitle,
      'flagSettingsIntegrationSeerrTitle' =>
        localizations.flagSettingsIntegrationSeerrTitle,
      'flagSettingsSectionComponentVariantsTitle' =>
        localizations.flagSettingsSectionComponentVariantsTitle,
      'flagComponentCarouselSpotlightBackdropTitle' =>
        localizations.flagComponentCarouselSpotlightBackdropTitle,
      _ => definition.id,
    };
  }

  /// Returns the localized description for [definition].
  static String resolveDescription({
    required FeatureSettingsLocalizations localizations,
    required FeatureFlagDefinition definition,
  }) {
    return switch (definition.descriptionKey) {
      'flagModuleCatalogueDescription' =>
        localizations.flagModuleCatalogueDescription,
      'flagSectionCatalogueFiltersDescription' =>
        localizations.flagSectionCatalogueFiltersDescription,
      'flagSectionCatalogueTrendingDescription' =>
        localizations.flagSectionCatalogueTrendingDescription,
      'flagModuleMoviesDescription' =>
        localizations.flagModuleMoviesDescription,
      'flagSectionMoviesFiltersDescription' =>
        localizations.flagSectionMoviesFiltersDescription,
      'flagModuleSeriesDescription' =>
        localizations.flagModuleSeriesDescription,
      'flagSectionSeriesFiltersDescription' =>
        localizations.flagSectionSeriesFiltersDescription,
      'flagModuleSettingsDescription' =>
        localizations.flagModuleSettingsDescription,
      'flagSectionSettingsDiagnosticsDescription' =>
        localizations.flagSectionSettingsDiagnosticsDescription,
      'flagSectionSettingsGlassGalleryDescription' =>
        localizations.flagSectionSettingsGlassGalleryDescription,
      'flagSettingsIntegrationJellyfinDescription' =>
        localizations.flagSettingsIntegrationJellyfinDescription,
      'flagSettingsIntegrationSeerrDescription' =>
        localizations.flagSettingsIntegrationSeerrDescription,
      'flagSettingsSectionComponentVariantsDescription' =>
        localizations.flagSettingsSectionComponentVariantsDescription,
      'flagComponentCarouselSpotlightBackdropDescription' =>
        localizations.flagComponentCarouselSpotlightBackdropDescription,
      _ => definition.descriptionKey,
    };
  }

  /// Returns the localized lifecycle badge label for [lifecycle].
  static String resolveLifecycleBadge({
    required FeatureSettingsLocalizations localizations,
    required FeatureFlagLifecycle lifecycle,
  }) {
    return switch (lifecycle) {
      FeatureFlagLifecycle.permanent => localizations.featureFlagBadgePermanent,
      FeatureFlagLifecycle.experimental =>
        localizations.featureFlagBadgeExperimental,
    };
  }
}

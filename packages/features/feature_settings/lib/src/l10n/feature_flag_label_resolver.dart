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
      'flagSectionCatalogueRecommendationsTitle' =>
        localizations.flagSectionCatalogueRecommendationsTitle,
      'flagSectionCatalogueWatchlistTitle' =>
        localizations.flagSectionCatalogueWatchlistTitle,
      'flagSectionCatalogueRecentRequestsTitle' =>
        localizations.flagSectionCatalogueRecentRequestsTitle,
      'flagSectionCataloguePopularMoviesTitle' =>
        localizations.flagSectionCataloguePopularMoviesTitle,
      'flagSectionCataloguePopularSeriesTitle' =>
        localizations.flagSectionCataloguePopularSeriesTitle,
      'flagSectionCatalogueUpcomingMoviesTitle' =>
        localizations.flagSectionCatalogueUpcomingMoviesTitle,
      'flagSectionCatalogueUpcomingSeriesTitle' =>
        localizations.flagSectionCatalogueUpcomingSeriesTitle,
      'flagSectionDetailJellyfinCrossLinkTitle' =>
        localizations.flagSectionDetailJellyfinCrossLinkTitle,
      'flagModuleLibraryTitle' => localizations.flagModuleLibraryTitle,
      'flagSectionLibraryFiltersTitle' =>
        localizations.flagSectionLibraryFiltersTitle,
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
      'flagCapabilityPlayerEnabledTitle' =>
        localizations.flagCapabilityPlayerEnabledTitle,
      'flagPlayerFeatureSkipSegmentsTitle' =>
        localizations.flagPlayerFeatureSkipSegmentsTitle,
      'flagPlayerFeatureAutoplayNextEpisodeTitle' =>
        localizations.flagPlayerFeatureAutoplayNextEpisodeTitle,
      'flagPlayerFeatureCastTitle' => localizations.flagPlayerFeatureCastTitle,
      'flagPlayerFeatureCastVpnRelayTitle' =>
        localizations.flagPlayerFeatureCastVpnRelayTitle,
      'flagCapabilityDetailTrailersTitle' =>
        localizations.flagCapabilityDetailTrailersTitle,
      'flagDetailBackgroundTrailerAutoplayTitle' =>
        localizations.flagDetailBackgroundTrailerAutoplayTitle,
      'flagCapabilityDetailCreditsTitle' =>
        localizations.flagCapabilityDetailCreditsTitle,
      'flagCapabilityVpnWireguardTitle' =>
        localizations.flagCapabilityVpnWireguardTitle,
      'flagSectionSettingsNetworkTransportTitle' =>
        localizations.flagSectionSettingsNetworkTransportTitle,
      'flagTvOverscanSafeAreaTitle' =>
        localizations.flagTvOverscanSafeAreaTitle,
      'flagTvCollapsibleNavigationRailTitle' =>
        localizations.flagTvCollapsibleNavigationRailTitle,
      'flagCapabilityOnboardingPhoneCompanionTitle' =>
        localizations.flagCapabilityOnboardingPhoneCompanionTitle,
      'flagCapabilityJellyfinQuickConnectTitle' =>
        localizations.flagCapabilityJellyfinQuickConnectTitle,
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
      'flagSectionCatalogueRecommendationsDescription' =>
        localizations.flagSectionCatalogueRecommendationsDescription,
      'flagSectionCatalogueWatchlistDescription' =>
        localizations.flagSectionCatalogueWatchlistDescription,
      'flagSectionCatalogueRecentRequestsDescription' =>
        localizations.flagSectionCatalogueRecentRequestsDescription,
      'flagSectionCataloguePopularMoviesDescription' =>
        localizations.flagSectionCataloguePopularMoviesDescription,
      'flagSectionCataloguePopularSeriesDescription' =>
        localizations.flagSectionCataloguePopularSeriesDescription,
      'flagSectionCatalogueUpcomingMoviesDescription' =>
        localizations.flagSectionCatalogueUpcomingMoviesDescription,
      'flagSectionCatalogueUpcomingSeriesDescription' =>
        localizations.flagSectionCatalogueUpcomingSeriesDescription,
      'flagSectionDetailJellyfinCrossLinkDescription' =>
        localizations.flagSectionDetailJellyfinCrossLinkDescription,
      'flagModuleLibraryDescription' =>
        localizations.flagModuleLibraryDescription,
      'flagSectionLibraryFiltersDescription' =>
        localizations.flagSectionLibraryFiltersDescription,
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
      'flagCapabilityPlayerEnabledDescription' =>
        localizations.flagCapabilityPlayerEnabledDescription,
      'flagPlayerFeatureSkipSegmentsDescription' =>
        localizations.flagPlayerFeatureSkipSegmentsDescription,
      'flagPlayerFeatureAutoplayNextEpisodeDescription' =>
        localizations.flagPlayerFeatureAutoplayNextEpisodeDescription,
      'flagPlayerFeatureCastDescription' =>
        localizations.flagPlayerFeatureCastDescription,
      'flagPlayerFeatureCastVpnRelayDescription' =>
        localizations.flagPlayerFeatureCastVpnRelayDescription,
      'flagCapabilityDetailTrailersDescription' =>
        localizations.flagCapabilityDetailTrailersDescription,
      'flagDetailBackgroundTrailerAutoplayDescription' =>
        localizations.flagDetailBackgroundTrailerAutoplayDescription,
      'flagCapabilityDetailCreditsDescription' =>
        localizations.flagCapabilityDetailCreditsDescription,
      'flagCapabilityVpnWireguardDescription' =>
        localizations.flagCapabilityVpnWireguardDescription,
      'flagSectionSettingsNetworkTransportDescription' =>
        localizations.flagSectionSettingsNetworkTransportDescription,
      'flagTvOverscanSafeAreaDescription' =>
        localizations.flagTvOverscanSafeAreaDescription,
      'flagTvCollapsibleNavigationRailDescription' =>
        localizations.flagTvCollapsibleNavigationRailDescription,
      'flagCapabilityOnboardingPhoneCompanionDescription' =>
        localizations.flagCapabilityOnboardingPhoneCompanionDescription,
      'flagCapabilityJellyfinQuickConnectDescription' =>
        localizations.flagCapabilityJellyfinQuickConnectDescription,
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

/// Typed identifier constants for all registered Openfin feature flags.
///
/// Naming convention:
/// - `module.<name>` for Level-1 page modules (Floating Glass Dock targets).
/// - `section.<module>.<name>` for Level-2 independent UI slot sections.
abstract final class FeatureFlagIds {
  /// Level-1 module flag controlling the Catalogue (Seerr) destination.
  static const String moduleCatalogue = 'module.catalogue';

  /// Level-1 module flag controlling the unified Library (Jellyfin) destination.
  static const String moduleLibrary = 'module.library';

  /// Level-1 module flag for Settings (core-required; locked enabled).
  static const String moduleSettings = 'module.settings';

  /// Level-2 section flag controlling the Catalogue Filter button and Glass
  /// Filter Popup (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueFilters = 'section.catalogue.filters';

  /// Level-2 section flag controlling the Seerr Trending section inside the
  /// Catalogue For You hub (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueTrending = 'section.catalogue.trending';

  /// Level-2 section flag controlling the contextualized Recommended For You
  /// carousel inside the Catalogue For You hub
  /// (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueRecommendations =
      'section.catalogue.recommendations';

  /// Level-2 section flag controlling the signed-in user's native Seerr My
  /// Wishlist carousel inside the Catalogue For You hub
  /// (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueWatchlist = 'section.catalogue.watchlist';

  /// Level-2 section flag controlling the signed-in user's My Recent Requests
  /// carousel inside the Catalogue For You hub
  /// (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueRecentRequests =
      'section.catalogue.recent_requests';

  /// Level-2 section flag controlling the Popular Movies discovery carousel
  /// inside the Catalogue For You hub (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCataloguePopularMovies =
      'section.catalogue.popular_movies';

  /// Level-2 section flag controlling the Popular Series discovery carousel
  /// inside the Catalogue For You hub (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCataloguePopularSeries =
      'section.catalogue.popular_series';

  /// Level-2 section flag controlling the Upcoming Movies discovery carousel
  /// inside the Catalogue For You hub (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueUpcomingMovies =
      'section.catalogue.upcoming_movies';

  /// Level-2 section flag controlling the Upcoming Series discovery carousel
  /// inside the Catalogue For You hub (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueUpcomingSeries =
      'section.catalogue.upcoming_series';

  /// Level-2 section flag controlling the Library Filter button and Glass
  /// Filter Popup (`dependsOnFlags: [moduleLibrary]`).
  static const String sectionLibraryFilters = 'section.library.filters';

  /// Level-2 section flag controlling Runtime Diagnostics inside Settings.
  static const String sectionSettingsDiagnostics =
      'section.settings.diagnostics';

  /// Level-2 experimental section flag controlling the Glass Surface Gallery
  /// inside Settings → Appearance & Language.
  static const String sectionSettingsGlassGallery =
      'section.settings.glass_gallery';

  /// Level-2 section flag controlling the Jellyfin integration card inside
  /// Settings → Integrations (`UiSlotIds.settingsIntegrations`).
  static const String settingsIntegrationJellyfin =
      'settings.integration.jellyfin';

  /// Level-2 section flag controlling the Seerr integration card inside
  /// Settings → Integrations (`UiSlotIds.settingsIntegrations`).
  static const String settingsIntegrationSeerr = 'settings.integration.seerr';

  /// Level-2 section flag controlling the UI Components customization section
  /// inside Settings → UI Components (`UiSlotIds.settingsComponents`) and
  /// enabling custom component variant resolution across all slots.
  static const String settingsSectionComponentVariants =
      'settings.section.component_variants';

  /// Capability flag controlling availability of the `16:9` Spotlight Backdrop
  /// Carousel variant for `ComponentSlotIds.mediaCarousel`.
  static const String componentCarouselSpotlightBackdrop =
      'component.carousel.spotlight_backdrop';

  /// Level-2 section flag controlling cross-module Jellyfin availability
  /// matching and the *Open on Jellyfin* action inside Seerr Media Detail
  /// views (`dependsOnFlags: [moduleCatalogue, moduleLibrary]`).
  static const String sectionDetailJellyfinCrossLink =
      'section.detail.jellyfin_cross_link';

  /// Capability flag controlling the integrated video player route and all
  /// Play, Resume, and Restart entry points across Library and Media Detail.
  static const String capabilityPlayerEnabled = 'capability.player.enabled';

  /// Capability flag controlling Jellyfin MediaSegments querying and Skip
  /// Intro, Skip Outro, and Skip Recap pills during playback
  /// (`dependsOnFlags: [capabilityPlayerEnabled]`).
  static const String playerFeatureSkipSegments =
      'player.feature.skip_segments';

  /// Capability flag controlling Up Next episode prefetching and the Auto-Play
  /// Next Episode countdown card (`dependsOnFlags: [capabilityPlayerEnabled]`).
  static const String playerFeatureAutoplayNextEpisode =
      'player.feature.autoplay_next_episode';

  /// Capability flag controlling the top-right Cast button and Chromecast /
  /// AirPlay video casting (`dependsOnFlags: [capabilityPlayerEnabled]`).
  static const String playerFeatureCast = 'player.feature.cast';

  /// Capability flag controlling the embedded session-scoped LAN Cast relay
  /// proxy that enables Chromecast and AirPlay casting while WireGuard VPN
  /// transport mode is active
  /// (`dependsOnFlags: [playerFeatureCast, capabilityVpnWireguardEnabled]`).
  static const String playerFeatureCastVpnRelay =
      'player.feature.cast_vpn_relay';

  /// Capability flag controlling all Media Detail trailer discovery, ambient
  /// background trailer playback, and the fullscreen **Watch Trailer** action
  /// across Catalogue and Library detail views.
  static const String capabilityDetailTrailers = 'capability.detail.trailers';

  /// Capability flag controlling automatic muted ambient background trailer
  /// playback inside the upper `16:9` header of Movie and Series detail views
  /// (`dependsOnFlags: [capabilityDetailTrailers]`).
  static const String detailFeatureBackgroundTrailerAutoplay =
      'detail.feature.background_trailer_autoplay';

  /// Capability flag controlling Extended Metadata & Credits (Key Credits
  /// block and horizontal Cast rail) across both Library and Catalogue Media
  /// Detail views.
  static const String capabilityDetailCredits = 'capability.detail.credits';

  /// Capability flag controlling availability of the isolated userspace
  /// WireGuard VPN transport engine and selectable `Web` vs `VPN` routing.
  static const String capabilityVpnWireguardEnabled =
      'capability.vpn.wireguard.enabled';

  /// Level-2 section flag controlling Tab #1 (`Network & VPN`, `priority: 5`)
  /// inside Settings → Integrations (`UiSlotIds.settingsIntegrations`)
  /// (`dependsOnFlags: [moduleSettings, capabilityVpnWireguardEnabled]`).
  static const String sectionSettingsNetworkTransportEnabled =
      'section.settings.network_transport.enabled';

  /// TV-only capability flag controlling the 5% (`48dp × 27dp`) overscan safe
  /// area applied around the 10-foot TV shell (`apps/openfin_tv`).
  static const String tvFeatureOverscanSafeArea =
      'tv.feature.overscan_safe_area';

  /// TV-only capability flag controlling whether the Left Glass Navigation Rail
  /// automatically collapses to compact icons while browsing content and
  /// expands with localized labels when focused (`apps/openfin_tv`).
  static const String tvFeatureCollapsibleNavigationRail =
      'tv.feature.collapsible_navigation_rail';

  /// Capability flag controlling the ephemeral LAN Phone Companion QR
  /// onboarding portal (`defaults: true` on `tv`, `false` on `mobile` and
  /// `desktop`, unsupported on `web`; `dependsOnFlags: [moduleSettings]`).
  static const String capabilityOnboardingPhoneCompanion =
      'capability.onboarding.phone_companion';

  /// Capability flag controlling passwordless 6-digit Jellyfin Quick Connect
  /// authentication across TV and Mobile
  /// (`dependsOnFlags: [settingsIntegrationJellyfin]`).
  static const String capabilityJellyfinQuickConnect =
      'capability.jellyfin.quick_connect';
}

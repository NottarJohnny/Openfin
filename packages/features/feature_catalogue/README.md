# `feature_catalogue`

Openfin's Seerr Catalogue feature module (`module.catalogue`) providing full-bleed `2:3` poster browsing, debounced tab-scoped search, core TMDB/Seerr discovery filters, infinite scroll pagination, an extensible **For You** discovery hub, and an injectable Adaptive Master-Detail container.

## Responsibility
- Registers the `catalogue` Level-1 module (`CatalogueModuleManifest`) and its Level-2 flags (`section.catalogue.filters`, all 8 `For You` discovery rails `section.catalogue.trending` / `recommendations` / `watchlist` / `recent_requests` / `popular_movies` / `popular_series` / `upcoming_movies` / `upcoming_series`, and `section.detail.jellyfin_cross_link`) and sections targeting `UiSlotIds.catalogueForYouSections` (rendered via `ComponentSlotIds.mediaCarousel`) and `UiSlotIds.mediaDetailActions`.
- Coordinates Movies, Series, and For You discovery, debounced search, infinite pagination, pull-to-refresh, and live feature-flag / locale reactions via `CatalogueNotifier` and per-rail `CatalogueForYouRailNotifier` instances (with Jellyfin-to-Seerr multi-seed recommendation fallback, live Media Detail Wishlist synchronization, and automatic background refresh of the `recentRequests` rail after Media Detail request creation, cancellation, or media deletion).
- Renders an Adaptive full-width grid that expands to `38% / 62%` split Master-Detail on landscape viewports (`>= 600dp`) or a dismissible elevated Glass Popup on portrait/compact viewports — while the **For You** discovery hub uses `AdaptiveDetailPresentationMode.popupAlways` to keep horizontal carousels full-width across every breakpoint and animate selected cards into a centered elevated Glass Popup. Hosts `CatalogueMediaDetailContainerWidget` inside `UiSlotIds.catalogueDetail` with `ComponentSlotIds.mediaDetail` layout injection, Seerr Request modal (with `403` default-profile fallback), pending request cancellation, Admin vs Standard adaptive removal, and live Jellyfin cross-link enrichment.

## Public API Surface
Exported exclusively through `package:feature_catalogue/feature_catalogue.dart`:
- **Module**: `CatalogueModuleManifest`.
- **Localization**: `FeatureCatalogueLocalizations`.
- **Domain**: `CatalogueTab`, `CatalogueDetailTarget`, `CatalogueFeatureFlagsState`, `CatalogueForYouRailId`, `CatalogueRecommendationSeedSource`, `CatalogueDefaultSeasonResolver`, `CatalogueFilterValidationResult`, `CatalogueFilterValidator`, `SeerrRequestDialogSelection`.
- **Presentation State & Providers**: `CatalogueSeerrSessionState`, `CatalogueFeedViewState`, `CatalogueViewState`, `CatalogueMediaDetailViewState`, `CatalogueForYouRailState`, `seerrCatalogueServiceProvider`, `seerrMediaDetailServiceProvider`, `catalogueSeerrSessionProvider`, `catalogueFeatureFlagsProvider`, `catalogueSlotEntriesProvider`, `catalogueMediaDetailPreferencesProvider`, `catalogueActiveCarouselVariantProvider`, `catalogueResetCarouselVariantCallbackProvider`, `catalogueActiveDetailVariantProvider`, `catalogueResetDetailVariantCallbackProvider`, `catalogueJellyfinSeedResolverProvider`, `catalogueJellyfinCrossLinkResolverProvider`, `catalogueOpenOnJellyfinCallbackProvider`, `catalogueOpenTrailerCallbackProvider`, `catalogueAmbientTrailerDependenciesProvider`, `catalogueProvider`, `CatalogueNotifier`, `catalogueForYouRailProvider`, `CatalogueForYouRailNotifier`, `catalogueMediaDetailProvider`, `CatalogueMediaDetailNotifier`.
- **Presentation Pages & Containers**: `CatalogueModulePage`, `CatalogueMediaDetailContainerWidget`.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core`, `openfin_design_system` only.
- **Strict isolation**: Zero imports of `openfin_connector_seerr`, `feature_settings`, or `go_router`. Navigation intents and fail-closed VPN transport recovery flags (`isVpnSetupRequired`, `isVpnDisconnected`, `isMissingActiveModeUrl`) are injected via callbacks and `CatalogueSeerrSessionState` from the app shell.
- **Zero blur on scrolling cards**: Poster cards and skeletons strictly omit `BackdropFilter`.

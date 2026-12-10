# `feature_catalogue`

Openfin's Seerr Catalogue feature module (`module.catalogue`) providing full-bleed `2:3` poster browsing, debounced tab-scoped search, core TMDB/Seerr discovery filters, infinite scroll pagination, an extensible **For You** discovery hub, and an injectable Adaptive Master-Detail container.

## Responsibility
- Registers the `catalogue` Level-1 module (`CatalogueModuleManifest`) and its Level-2 flags (`section.catalogue.filters`, `section.catalogue.trending`, `section.detail.jellyfin_cross_link`) and sections (`catalogue.section.trending` targeting `UiSlotIds.catalogueForYouSections`, `catalogue.section.detail.jellyfin_cross_link` targeting `UiSlotIds.mediaDetailActions`).
- Coordinates Movies, Series, and For You discovery, debounced search, infinite pagination, pull-to-refresh, and live feature-flag / locale reactions via `CatalogueNotifier`.
- Renders an Adaptive full-width grid that expands to `38% / 62%` split Master-Detail on landscape viewports (`>= 600dp`) or a dismissible elevated Glass Popup on portrait/compact viewports, hosting `CatalogueMediaDetailContainerWidget` inside `UiSlotIds.catalogueDetail` with `ComponentSlotIds.mediaDetail` layout injection, Seerr Request modal (with `403` default-profile fallback), pending request cancellation, Admin vs Standard adaptive removal, and live Jellyfin cross-link enrichment.

## Public API Surface
Exported exclusively through `package:feature_catalogue/feature_catalogue.dart`:
- **Module**: `CatalogueModuleManifest`.
- **Localization**: `FeatureCatalogueLocalizations`.
- **Domain**: `CatalogueTab`, `CatalogueDetailTarget`, `CatalogueDefaultSeasonResolver`, `CatalogueFilterValidationResult`, `CatalogueFilterValidator`, `SeerrRequestDialogSelection`.
- **Presentation State & Providers**: `CatalogueSeerrSessionState`, `CatalogueFeedViewState`, `CatalogueViewState`, `CatalogueMediaDetailViewState`, `seerrCatalogueServiceProvider`, `seerrMediaDetailServiceProvider`, `catalogueSeerrSessionProvider`, `catalogueFeatureFlagsProvider`, `catalogueSlotEntriesProvider`, `catalogueMediaDetailPreferencesProvider`, `catalogueActiveDetailVariantProvider`, `catalogueResetDetailVariantCallbackProvider`, `catalogueJellyfinCrossLinkResolverProvider`, `catalogueOpenOnJellyfinCallbackProvider`, `catalogueProvider`, `CatalogueNotifier`, `catalogueMediaDetailProvider`, `CatalogueMediaDetailNotifier`.
- **Presentation Pages & Containers**: `CatalogueModulePage`, `CatalogueMediaDetailContainerWidget`.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core`, `openfin_design_system` only.
- **Strict isolation**: Zero imports of `openfin_connector_seerr`, `feature_settings`, or `go_router`. Navigation intents are injected via callbacks from the app shell.
- **Zero blur on scrolling cards**: Poster cards and skeletons strictly omit `BackdropFilter`.

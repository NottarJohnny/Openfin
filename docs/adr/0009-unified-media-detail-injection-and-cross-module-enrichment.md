# ADR-0009: Unified Injectable Media Detail Contract, Configurable Pill Preferences & Cross-Module Enrichment

- **Status:** Accepted
- **Date:** 2026-12-10
- **Related Issue:** [#13](https://github.com/NottarJohnny/Openfin/issues/13)

---

## Context

Both `feature_library` (Jellyfin personal Movies & Series) and `feature_catalogue` (Seerr discovery & requests) render rich Movie and TV Series detail experiences inside Openfin's Adaptive Master-Detail panes (`UiSlotIds.libraryDetail` and `UiSlotIds.catalogueDetail`).

Previously, both modules mounted temporary preview placeholders, risking duplicated detail layouts, divergent episode/season UX, and horizontal feature coupling when surfacing Jellyfin availability on Seerr items. Meanwhile, Openfin's Dynamic UI Component Injection engine (ADR-0007) already defines `ComponentSlotIds.mediaDetail`, and downstream features require:
- hot-swappable detail layout variants without touching feature business logic,
- user-configurable visibility over metadata pill families (Settings UI deferred to #30),
- seamless Jellyfin availability enrichment & deep-link navigation from Seerr items without horizontal `feature_catalogue` → `feature_library` imports, and
- graceful handling of Seerr permission differences (`403` on Radarr/Sonarr profile endpoints, and Admin vs Standard media removal).

---

## Decision

1. **Unified Headless `MediaDetailContract` & Injectable `ComponentSlotIds.mediaDetail`:**
   - Define a pure-UI, source-agnostic `MediaDetailContract` (and pure-UI pill, language pill, action, season, and episode models) inside `packages/openfin_design_system`.
   - Register `ComponentSlotIds.mediaDetail` and its built-in default layout variant `ComponentVariantIds.detailStandardPoster` (`StandardPosterMediaDetailWidget`) in `DefaultComponentCatalog`.
   - Both `LibraryMediaDetailContainerWidget` (`feature_library`) and `CatalogueMediaDetailContainerWidget` (`feature_catalogue`) map their domain state into `MediaDetailContract` and mount the active variant through `ComponentVariantHostWidget(slotId: ComponentSlotIds.mediaDetail)`, allowing future layout variants (e.g., *Immersive Backdrop Hero*, *Editorial Split*) to be hot-swapped live with zero feature coupling.
   - All scrolling episode cards, season pills, metadata pills, and icon action buttons strictly omit `BackdropFilter` to stay within Openfin's `<= 2` active blur-layer budget, while `StandardPosterMediaDetailWidget` applies `context.openfinDockBottomInset` inside its scroll padding so content glides behind the Floating Glass Dock.

2. **Persistent Pre-First-Frame `MediaDetailDisplayPreferences` (10 Independent Toggles):**
   - Model the 10 metadata pill families in `openfin_core` (`MediaDetailDisplayPreferences`, all defaulting to `true`) with `showAudioLanguages` and `showSubtitleLanguages` kept strictly independent.
   - Persist via `PersistentMediaDetailPreferencesService` (`openfin.media_detail_preferences.v1`) with JSON corruption recovery, hydrate pre-first-frame in `LocalStartupPreferencesHydrationService`, and expose reactively via `mediaDetailPreferencesProvider` in `feature_settings` (bridged to `feature_library` and `feature_catalogue` at the composition root). User-facing pill toggles in Settings are deferred to #30.

3. **Zero-Coupling Cross-Module Jellyfin Enrichment (`section.detail.jellyfin_cross_link`):**
   - Register `FeatureFlagIds.sectionDetailJellyfinCrossLink` (`dependsOnFlags: [module.catalogue, module.library]`) and an `OpenfinSectionDescriptor` targeting `UiSlotIds.mediaDetailActions` in `CatalogueModuleManifest`.
   - Bridge `catalogueJellyfinCrossLinkResolverProvider` (delegating to `JellyfinMediaDetailService.findItemByExternalIds`) and `catalogueOpenOnJellyfinCallbackProvider` (navigating to `/library?openItemId=...&openMediaType=...`) exclusively inside `apps/openfin_mobile` (`OpenfinMobileBootstrap` + `openfinMobileRouterProvider`).
   - Toggling `section.detail.jellyfin_cross_link` OFF live immediately hides the Jellyfin badge and *Open on Jellyfin* action and skips/cancels Jellyfin lookup calls without reloading Seerr Detail.

4. **Seerr `403` Profile Fallback & Adaptive Removal:**
   - `DioSeerrMediaDetailService.getArrServers` maps HTTP `403 Forbidden` to `ResultStatus.unauthorized` (`OpenfinErrorCodes.seerrInsufficientPermissions`), allowing `SeerrRequestMediaDialogWidget` to seamlessly degrade to Seerr's default server profile (retaining 4K toggle when permitted and season selection for TV) without displaying an error.
   - `SeerrPermissionFlags` evaluates bitmask capabilities so Admin / Manage Requests users (`canDirectRemoveMedia`) get direct media deletion (with optional Radarr/Sonarr `/file` deletion before media record deletion), whereas standard users get a confirmation dialog with an optional note submitting a pre-filled *"Removal request"* issue (`POST /api/v1/issue`, `issueType: 4`).

---

## Consequences

### Positive
- Single, consistent Glassmorphism Movie & Series Detail experience across Library and Catalogue with zero horizontal imports between `feature_library`, `feature_catalogue`, and `feature_settings`.
- Instant live reactivity for all 10 metadata pill families and `section.detail.jellyfin_cross_link`.
- Ready for downstream #30 (Settings pill toggles UI), #24 (`openfin_player` wired via `libraryPlaybackCallbackProvider` & `MediaPlaybackIntent`), and future injectable detail layout variants.

### Trade-offs & Mitigations
- Each feature maintains its own lightweight `ContractMapper` (`LibraryMediaDetailContractMapper` / `CatalogueMediaDetailContractMapper`) to translate domain entities and localized strings into `MediaDetailContract`, keeping `openfin_design_system` 100% pure UI and free of domain or l10n dependencies.
- Deep-linking from Seerr to Jellyfin via `/library?openItemId=...&openMediaType=...` seeds a lightweight placeholder selection if the item is not yet in the currently loaded Library grid page; `LibraryMediaDetailNotifier` immediately fetches the full Jellyfin item metadata.

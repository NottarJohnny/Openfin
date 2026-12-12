# Implementation Plan — Issue #47: Refine For You Carousels, Card-to-Popup Detail Transition, and My Recent Requests Loading Fix

- **Issue**: `#47` (`feat(catalogue): refine For You carousels, add card-to-popup detail transition, and fix My Recent Requests loading`)
- **Branch**: `feat/47-for-you-carousels-popup-and-requests`
- **Status**: Approved & Archived

> **Scope Alignment Note:** Centered elevated Glass popup presentation (`AdaptiveDetailPresentationMode.popupAlways`) with card-to-popup morph transition applies to **all** carousels in `Catalogue → For You` — both `SpotlightBackdropCarouselWidget` (`16:9`) and `ClassicPosterRailCarouselWidget` (`2:3`) — across all breakpoints (mobile, tablet, desktop) while keeping horizontal discovery rails full-width underneath. Standard browsing grids (`Catalogue → Movies`, `Catalogue → Series`, active Search results, and `Library`) retain the default `AdaptiveDetailPresentationMode.adaptive` behavior (`38% / 62%` side-by-side split on landscape viewports `>= 600dp`, centered popup on compact/portrait).

---

## 1. Architectural Impact & Package Boundaries

| Package | Role in Feature #47 | Allowed Internal Openfin Dependencies |
| :--- | :--- | :--- |
| `openfin_connector_seerr` | Remove unsupported `sort: 'added'` query parameter on `GET api/v1/user/{userId}/requests` (`take` and `skip` only, matching Seerr's OpenAPI schema); harden `SeerrMediaMetadataHydrator` per-item resilience (`TypeError` alongside `FormatException` and dropping items with empty titles while preserving `401`/`403` rethrow); update `README.md` | `openfin_core` |
| `feature_settings` | Re-hydrate valid positive numeric `userProfile.userId` into `SeerrSessionCredentials` inside `SeerrConnectionNotifier._applyValidationResult` and persist repaired credentials back to `ServerCredentialsVaultService` via `SaveSeerrCredentialsRequest` (guarded by `_sessionEpoch`, non-blocking on vault write errors) | `openfin_core`, `openfin_design_system` |
| `apps/openfin_mobile` | Harden `catalogueSeerrSessionProvider` in `OpenfinMobileBootstrap` to prefer a valid positive `int.tryParse(userProfile.userId)` and fall back to positive `int.tryParse(credentials.userId)` when `userProfile.userId` is null, blank, or invalid | Composition root |
| `openfin_design_system` | Pure-UI `AdaptiveDetailPresentationMode` enum and `GlassCardToPopupTransitionOverlayWidget`; update `AdaptiveExpandableDetailScaffold`, `MediaCarouselItemData` (`ratingLabel`), `MediaCarouselContract` (`onItemSelectedWithOrigin`), `ClassicPosterRailCarouselWidget` (unified full-bleed `2:3` cards + origin rect capture), `SpotlightBackdropCarouselWidget` (compact `220..260dp` `16:9` cards + dynamic `viewportFraction` + origin rect capture), `MediaSpotlightBackdropCardWidget`, `MediaSpotlightSkeletonCardWidget`, barrel exports, and `README.md` | None (pure Flutter/UI, zero `openfin_core` imports) |
| `feature_catalogue` | Map `voteAverage > 0` to `MediaCarouselItemData.ratingLabel` in `CatalogueMediaCarouselItemMapper`; trigger non-blocking background refresh of `CatalogueForYouRailId.recentRequests` after `submitMediaRequest`, `cancelPendingRequest`, and `deleteMedia`; forward `onItemSelectedWithOrigin` through `CatalogueForYouCarouselSectionWidget` and `CatalogueForYouHubWidget`; wire `AdaptiveDetailPresentationMode.popupAlways` and transient `_selectedDetailOriginRect` in `CatalogueModulePage`; update `README.md` | `openfin_core`, `openfin_design_system` |

---

## 2. Core & UI Contracts

- **`openfin_connector_seerr`**:
  - `GET api/v1/user/{userId}/requests` sends strictly OpenAPI-compliant `take` and `skip` query parameters (no `sort` parameter, which Seerr's `express-openapi-validator` rejects with HTTP `400`).
  - `SeerrMediaMetadataHydrator` skips individual malformed/partial TMDB items (`FormatException`, `TypeError`, or empty `title.trim()`) without failing the rail, while still propagating `401`/`403` `DioException`s.
- **`openfin_design_system` (Pure-UI, Zero `openfin_core` Coupling)**:
  - `AdaptiveDetailPresentationMode { adaptive, popupAlways }`
  - `GlassCardToPopupTransitionOverlayWidget` — animated scrim barrier (`expandable_compact_detail_barrier`) + elevated Glass popup (`expandable_compact_detail_popup`, `GlassSurfaceLevel.elevated`, `OpenfinRadius.extraLarge`) morphing from `originGlobalRect` into centered popup bounds and collapsing smoothly back on close.
  - `MediaCarouselItemData.ratingLabel` (`String?`, included in `==` and `hashCode`).
  - `MediaCarouselContract.onItemSelectedWithOrigin` (`void Function(MediaCarouselItemData item, Rect? sourceGlobalRect)?`), 100% backward-compatible with `onItemSelected`.

---

## 3. File & Class Inventory (One Class Per File)

### Created Files
- `packages/openfin_design_system/lib/src/layout/adaptive_detail_presentation_mode.dart` (`AdaptiveDetailPresentationMode`)
- `packages/openfin_design_system/lib/src/layout/glass_card_to_popup_transition_overlay_widget.dart` (`GlassCardToPopupTransitionOverlayWidget` + `_GlassCardToPopupTransitionOverlayWidgetState`)

### Modified Files
- `packages/openfin_connector_seerr/lib/src/data/services/dio_seerr_catalogue_service.dart` (`DioSeerrCatalogueService`)
- `packages/openfin_connector_seerr/lib/src/data/client/seerr_media_metadata_hydrator.dart` (`SeerrMediaMetadataHydrator`)
- `packages/openfin_connector_seerr/README.md`
- `packages/features/feature_settings/lib/src/presentation/providers/integrations/seerr_connection_notifier.dart` (`SeerrConnectionNotifier`)
- `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` (`OpenfinMobileBootstrap`)
- `packages/openfin_design_system/lib/src/layout/adaptive_expandable_detail_scaffold.dart` (`AdaptiveExpandableDetailScaffold`)
- `packages/openfin_design_system/lib/openfin_design_system.dart`
- `packages/openfin_design_system/lib/src/components/media/media_carousel_item_data.dart` (`MediaCarouselItemData`)
- `packages/openfin_design_system/lib/src/components/media/media_carousel_contract.dart` (`MediaCarouselContract`)
- `packages/openfin_design_system/lib/src/components/media/classic_poster_rail_carousel_widget.dart` (`ClassicPosterRailCarouselWidget`)
- `packages/openfin_design_system/lib/src/components/media/spotlight_backdrop_carousel_widget.dart` (`SpotlightBackdropCarouselWidget`)
- `packages/openfin_design_system/lib/src/components/media/media_spotlight_backdrop_card_widget.dart` (`MediaSpotlightBackdropCardWidget`)
- `packages/openfin_design_system/lib/src/components/media/media_spotlight_skeleton_card_widget.dart` (`MediaSpotlightSkeletonCardWidget`)
- `packages/openfin_design_system/README.md`
- `packages/features/feature_catalogue/lib/src/presentation/widgets/sections/catalogue_media_carousel_item_mapper.dart` (`CatalogueMediaCarouselItemMapper`)
- `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_media_detail_notifier.dart` (`CatalogueMediaDetailNotifier`)
- `packages/features/feature_catalogue/lib/src/presentation/widgets/sections/catalogue_for_you_carousel_section_widget.dart` (`CatalogueForYouCarouselSectionWidget`)
- `packages/features/feature_catalogue/lib/src/presentation/widgets/sections/catalogue_for_you_hub_widget.dart` (`CatalogueForYouHubWidget`)
- `packages/features/feature_catalogue/lib/src/presentation/pages/catalogue_module_page.dart` (`CatalogueModulePage`)
- `packages/features/feature_catalogue/README.md`

---

## 4. Feature Flags & Runtime Hot-Toggling

- No new feature flags required; all changes operate cleanly inside existing `module.catalogue`, `section.catalogue.recent_requests`, and `ComponentSlotIds.mediaCarousel` (`carouselClassicPosterRail` / `carouselSpotlightBackdrop`) hot-swap boundaries.
- Live component variant switching in `Settings → Components` continues to work without network reload and preserves popup presentation + origin-rect capture across both carousel variants.

---

## 5. Glass Design System, Blur Budget & EN/FR Localization

- **Zero `BackdropFilter` inside scrolling cards**: Both `FullBleedMediaPosterCardWidget` (used in `ClassicPosterRailCarouselWidget`) and `MediaSpotlightBackdropCardWidget` strictly omit `BackdropFilter`, keeping GPU blur strictly within the `<= 2` active layer budget (Layer 1: outer Glass pane; Layer 2: elevated popup / floating dock).
- **Compact `16:9` Spotlight Cards**: `SpotlightBackdropCarouselWidget` halves tablet/expanded max card width from `520dp` to `260dp` (`_minimumCardWidth = 220.0`, `_maximumCardWidth = 260.0`, `_minimumCardHeight = 132.0`), computing `PageController.viewportFraction` dynamically inside `LayoutBuilder` with an epsilon guard (`0.001`) so `260dp` cards stay crisp `16:9` (`~146.25dp`) without clipping badges, titles, or subtitles.
- **Unified Full-Bleed `2:3` Poster Rail**: `ClassicPosterRailCarouselWidget` uses `FullBleedMediaPosterCardWidget` and `FullBleedMediaPosterSkeletonCardWidget` with `railHeight = cardWidth / FullBleedMediaPosterCardWidget.posterAspectRatio` (zero external footer offset), displaying top-left rating pills and top-right status badges consistently with `Movies` and `Series` grids.
- **Localization**: No new user-facing strings introduced; all existing EN + FR labels and tooltips remain localized with zero hardcoded text.

---

## 6. Documentation

- Updated `README.md` in `openfin_connector_seerr`, `openfin_design_system`, and `feature_catalogue`.
- Added Dartdoc (`///`) on all new/updated public symbols and detailed `// WHY:` inline comments covering Seerr OpenAPI `sort` rejection, per-item hydration resilience, vault `userId` re-hydration, `OverflowBox` morph overflow protection, retained-child reverse collapse, Reduced Motion / null-origin fallbacks, dynamic `viewportFraction` sizing, and `recentRequests` background refresh.

---

## 7. Targeted Test Plan

- **`openfin_connector_seerr`**:
  - Verify `getUserRequests` sends only `take` and `skip` (no `sort` parameter).
  - Verify `SeerrMediaMetadataHydrator` drops per-item `TypeError` and empty-title responses without failing the rail while still propagating `401`/`403`.
- **`feature_settings`**:
  - Verify `SeerrConnectionNotifier` persists repaired numeric `userProfile.userId` back to `ServerCredentialsVaultService` when stored `userId` is empty, non-numeric, or stale, and does not demote `connected` state if vault write fails.
- **`apps/openfin_mobile`**:
  - Verify `catalogueSeerrSessionProvider` prefers positive `userProfile.userId` and falls back to positive `credentials.userId`.
- **`openfin_design_system`**:
  - `GlassCardToPopupTransitionOverlayWidget`: card-to-popup morph expansion/collapse without overflow, null-origin fallback, Reduced Motion instant show/unmount, barrier tap and Close dismissal.
  - `AdaptiveExpandableDetailScaffold`: `AdaptiveDetailPresentationMode.popupAlways` keeps master full-width and opens centered popup even on landscape `>= 600dp`, while `adaptive` retains `38/62` split.
  - `ClassicPosterRailCarouselWidget`: renders `FullBleedMediaPosterCardWidget`, exact `2:3` rail height, rating pill, and `onItemSelectedWithOrigin` global `Rect` capture.
  - `SpotlightBackdropCarouselWidget`: compact `<= 260dp` card width on tablet/desktop, dynamic `viewportFraction`, `16:9` aspect ratio without clipping, and `onItemSelectedWithOrigin` global `Rect` capture.
- **`feature_catalogue`**:
  - `CatalogueMediaCarouselItemMapper`: maps `voteAverage > 0` to `ratingLabel` (`toStringAsFixed(1)`) and omits `<= 0` or `null`.
  - `CatalogueMediaDetailNotifier`: triggers `recentRequests` rail refresh after `submitMediaRequest`, `cancelPendingRequest`, and `deleteMedia`.
  - `CatalogueModulePage`: `For You` tab opens centered elevated Glass popup on landscape tablets (`>= 600dp`) while keeping `Movies`/`Series` tabs in `38/62` split layout.

---

## 8. Execution Order

1. `openfin_connector_seerr` (`DioSeerrCatalogueService`, `SeerrMediaMetadataHydrator`, `README.md`).
2. `feature_settings` (`SeerrConnectionNotifier`) & `apps/openfin_mobile` (`OpenfinMobileBootstrap`).
3. `openfin_design_system` (`AdaptiveDetailPresentationMode`, `GlassCardToPopupTransitionOverlayWidget`, `AdaptiveExpandableDetailScaffold`, barrel exports, `MediaCarouselItemData`, `MediaCarouselContract`, `ClassicPosterRailCarouselWidget`, `SpotlightBackdropCarouselWidget`, `MediaSpotlightBackdropCardWidget`, `MediaSpotlightSkeletonCardWidget`, `README.md`).
4. `feature_catalogue` (`CatalogueMediaCarouselItemMapper`, `CatalogueMediaDetailNotifier`, `CatalogueForYouCarouselSectionWidget`, `CatalogueForYouHubWidget`, `CatalogueModulePage`, `README.md`).
5. Targeted tests, formatting, static analysis, and code review.

---

## Architectural Risks & Edge Cases

1. **Early-Frame `RenderFlex` Overflow During Card-to-Popup Morph**: Interpolating a popup container directly from a `136×204dp` or `256×144dp` card rect to a `520×672dp` dialog would overflow inner `Column` / `Row` children at `t = 0.0..0.3`. Mitigated by locking inner popup content inside `ClipRRect` + `OverflowBox` fixed to `targetRect.size` and cross-fading opacity over `Interval(0.25, 1.0)`.
2. **Abrupt Unmount on Dismissal**: Conditionally mounting the overlay via `if (hasDetail)` would skip reverse collapse. Mitigated by keeping `GlassCardToPopupTransitionOverlayWidget` mounted when popup presentation is active, retaining the last non-null `detail` subtree during `AnimationController.reverse()` inside `IgnorePointer`, and unmounting on `AnimationStatus.dismissed` (or immediately under Reduced Motion).
3. **Null or Unlaid-Out Card Origin `Rect`**: Deep-links, keyboard activation, or first-frame layout passes may lack a valid `RenderBox`. Mitigated by converting via `globalToLocal` only when `renderBox.attached && renderBox.hasSize` and otherwise falling back to a centered scale-and-fade transition.
4. **Stale Vault `userId` & Non-Blocking Vault Write Errors**: Legacy or partially migrated vault records may store blank or non-numeric `userId`. Re-hydrating from `GET /api/v1/auth/me` immediately repairs the in-memory session and persists asynchronously under `_sessionEpoch` without demoting a valid `connected` session to `vaultError` if the OS keyring write fails transiently.
5. **Seerr `express-openapi-validator` & Partial TMDB Hydration**: Removing `sort: 'added'` eliminates HTTP `400` failures on `/api/v1/user/{userId}/requests`, while per-item `TypeError`/empty-title guards prevent a single corrupted TMDB payload from failing the entire `My Recent Requests` or `My Wishlist` rail.

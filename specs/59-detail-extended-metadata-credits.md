# Implementation Plan — Media Detail Extended Metadata & Credits (#59)

> **Tracking & Scope**
> - **GitHub Issue:** [#59](https://github.com/NottarJohnny/Openfin/issues/59) — `feat(detail): add extended metadata and credits (director, cast & roles, etc.) to Media Detail views`
> - **Draft PR:** [#60](https://github.com/NottarJohnny/Openfin/pull/60) (`feat/59-detail-extended-metadata-credits`)
> - **Worktree:** `../openfin-worktrees/feat-59-detail-extended-metadata-credits`
> - **Scope:** Unified read-only Extended Metadata & Credits (**Key Credits** block + **Cast Horizontal Rail**) for both Movies & TV Series across Library (Jellyfin) and Catalogue (Seerr), positioned directly below Synopsis & Metadata/Technical/Language Pills and strictly before Seasons/Episodes, gated by hot-toggleable `capability.detail.credits` and 3 independent visibility toggles in **Settings → UI Components → Media Detail**.

---

## 1. Architectural Impact & Dependencies

- **Packages Created:** None.
- **Packages Modified:**
  - `packages/openfin_core` — Add source-agnostic `MediaCredits`, `MediaCastMember`, `MediaPrimaryCrewRole`, `MediaStudioRole`, `MediaCreditsNormalizer`, and `MediaCreditsTextFormatter` domain models/formatters; attach `credits` to `JellyfinMediaDetail` and `SeerrMediaDetail`; add `FeatureFlagIds.capabilityDetailCredits`; extend `MediaDetailDisplayPreferences`, `UpdateMediaDetailPreferencesRequest`, and `PersistentMediaDetailPreferencesService` with 3 backward-compatible credits visibility toggles (`showCreditsCrew`, `showCreditsStudios`, `showCreditsCast`).
  - `packages/openfin_connector_jellyfin` — Request `People,Studios` in `DioJellyfinMediaDetailService._detailFields`; add `JellyfinPersonDto` and `JellyfinMediaCreditsMapper`; add `JellyfinImageUrlBuilder.buildPersonPortraitUrl(...)`; map `People` & `Studios` into `JellyfinMediaDetail.credits`.
  - `packages/openfin_connector_seerr` — Add `SeerrCastMemberDto`, `SeerrCrewMemberDto`, and `SeerrMediaCreditsMapper`; add `SeerrCatalogueItemMapper.tmdbProfileBaseUrl` (`w185`); parse `createdBy`, `networks`, `productionCompanies`, and `credits.{cast,crew}` in `SeerrMediaDetailDto` and map into `SeerrMediaDetail.credits`.
  - `packages/openfin_design_system` — Add pure-UI credits data contracts (`MediaDetailCreditRowData`, `MediaDetailCastMemberData`, `MediaDetailCreditsSectionData`), `PersonInitialsExtractor`, and zero-blur reusable Glass widgets (`MediaDetailCreditRowWidget`, `MediaDetailKeyCreditsBlockWidget`, `MediaDetailCastPortraitWidget`, `MediaDetailCastCardWidget`, `MediaDetailCastRailWidget`, `MediaDetailCreditsSectionWidget`); extend `MediaDetailContract` and render `MediaDetailCreditsSectionWidget` in `StandardPosterMediaDetailWidget` directly below Synopsis/Pills and strictly before Seasons/Episodes.
  - `packages/features/feature_library` — Add `isDetailCreditsEnabled` to `libraryFeatureFlagsProvider`; extract `LibraryMediaCreditsContractMapper`; wire into `LibraryMediaDetailContractMapper` and `LibraryMediaDetailContainerWidget`; add EN + FR l10n keys.
  - `packages/features/feature_catalogue` — Add `isDetailCreditsEnabled` to `CatalogueFeatureFlagsState`; extract `CatalogueMediaCreditsContractMapper`; wire into `CatalogueMediaDetailContractMapper` and `CatalogueMediaDetailContainerWidget`; add EN + FR l10n keys.
  - `packages/features/feature_settings` — Register `FeatureFlagIds.capabilityDetailCredits` in `SettingsModuleManifest`; map EN + FR labels in `FeatureFlagLabelResolver`; add `MediaDetailCreditsToggleListWidget` and integrate into `SettingsComponentsMediaDetailTabWidget` (with locked switches + localized hint when `capability.detail.credits` is OFF and automatic Reset to Defaults coverage); add EN + FR l10n keys.
  - `apps/openfin_mobile` — Bridge `FeatureFlagIds.capabilityDetailCredits` into `libraryFeatureFlagsProvider` and `catalogueFeatureFlagsProvider` overrides in `OpenfinMobileBootstrap` (thin composition root only).
- **Dependency Graph Check:** Confirmed 100% compliant.
  - Zero `pubspec.yaml` dependency changes across the entire monorepo.
  - `openfin_core` retains zero internal Openfin dependencies.
  - `openfin_design_system` retains zero dependency on `openfin_core`, connectors, or features.
  - `openfin_connector_jellyfin` and `openfin_connector_seerr` depend solely on `openfin_core`.
  - Zero horizontal `feature_* → feature_*` imports and zero concrete connector imports in `feature_*`; all cross-package imports remain strictly barrel-only (`package:<pkg>/<pkg>.dart`).
- **ADR Required:** **No.** This feature extends established contracts (`ADR-0009` unified Media Detail injection, existing `MediaDetailDisplayPreferences` persistence, and the `capability.detail.*` flag pattern) without changing package boundaries, third-party dependencies, navigation, or state management.

---

## 2. Core Contracts (Requests & Results)

- **Requests (`BaseRequest` subclasses):**
  - `UpdateMediaDetailPreferencesRequest` (`packages/openfin_core/lib/src/domain/requests/preferences/update_media_detail_preferences_request.dart`, **MODIFIED**)
    - Extends `BaseRequest` (`actionType: ResultActionType.update`).
    - Adds 3 optional boolean fields alongside the existing 10 pill toggles:
      - `final bool? showCreditsCrew;`
      - `final bool? showCreditsStudios;`
      - `final bool? showCreditsCast;`
    - Updates `hasChanges`, `operator ==`, `hashCode`, and `toString()`. Submitting a request with `hasChanges == false` continues returning `ObjectResult.failure(status: ResultStatus.validationError, error: OpenfinErrorCodes.emptyMediaDetailPreferencesUpdate)`.
  - `GetMediaDetailPreferencesRequest` & `ResetMediaDetailPreferencesRequest` *(existing — unchanged; reset automatically restores all 13 toggles to `true` via `MediaDetailDisplayPreferences.defaults`)*.
  - `GetJellyfinMediaDetailRequest`, `GetSeerrMovieDetailRequest`, `GetSeerrTvDetailRequest` *(existing — unchanged; zero additional HTTP endpoints or request types required)*.
- **Results (`ObjectResult<T>`):**
  - `MediaDetailPreferencesService.getMediaDetailPreferences(GetMediaDetailPreferencesRequest)` → `Future<ObjectResult<MediaDetailDisplayPreferences>>` *(backward-compatible JSON hydration: missing credit keys in persisted v1 JSON payloads default cleanly to `true`; non-boolean values trigger `ResultStatus.partialSuccess` corruption recovery)*.
  - `MediaDetailPreferencesService.updateMediaDetailPreferences(UpdateMediaDetailPreferencesRequest)` → `Future<ObjectResult<MediaDetailDisplayPreferences>>`.
  - `MediaDetailPreferencesService.resetMediaDetailPreferences(ResetMediaDetailPreferencesRequest)` → `Future<ObjectResult<MediaDetailDisplayPreferences>>`.
  - `JellyfinMediaDetailService.getMediaDetail(GetJellyfinMediaDetailRequest)` → `Future<ObjectResult<JellyfinMediaDetail>>` *(now populated with `credits: MediaCredits`)*.
  - `SeerrMediaDetailService.getMovieDetail(GetSeerrMovieDetailRequest)` / `getTvDetail(GetSeerrTvDetailRequest)` → `Future<ObjectResult<SeerrMediaDetail>>` *(now populated with `credits: MediaCredits`)*.
- **Domain Entities (`openfin_core`):**
  - `MediaPrimaryCrewRole` (`director`, `creator`) — Explicit resolved label role for the primary creative lead row (handles TV series Creator → Director fallback cleanly).
  - `MediaStudioRole` (`studio`, `network`) — Explicit resolved label role for the studio/network row (handles Seerr TV Network → Production Company Studio fallback cleanly).
  - `MediaCastMember` (`id`, `name`, `role`, `profileImageUrl`) — Immutable cast credit entity.
  - `MediaCredits` (`primaryCrewRole`, `primaryCrewNames`, `writers`, `studioRole`, `studios`, `cast`, `static const empty`, `hasCrew`, `hasStudios`, `hasCast`, `hasAnyCredits`) — Immutable full credits container storing full deduplicated crew/studio lists (preserving exact total count for pluralization & `+{count} more` calculation) and deduplicated cast capped at 20.

---

## 3. Exact File & Class Inventory (1 Class Per File)

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/detail/media_primary_crew_role.dart` | `MediaPrimaryCrewRole` | Enum (`director`, `creator`) identifying the localized label family for the primary creative lead row. |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/detail/media_studio_role.dart` | `MediaStudioRole` | Enum (`studio`, `network`) identifying the localized label family for the studio/network row. |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/detail/media_cast_member.dart` | `MediaCastMember` | Immutable domain entity for a single cast member (`id`, `name`, `role`, `profileImageUrl`). |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/detail/media_credits.dart` | `MediaCredits` | Immutable unified credits entity (`primaryCrewRole`, `primaryCrewNames`, `writers`, `studioRole`, `studios`, `cast`, `empty`). |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/detail/media_credits_normalizer.dart` | `MediaCreditsNormalizer` | Pure-Dart case-insensitive name deduplication (preserving first-seen capitalization & order) and cast deduplication (by ID, fallback normalized name) + cap-at-20. |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/detail/media_credits_text_formatter.dart` | `MediaCreditsTextFormatter` | Pure-Dart display formatter capping Key Credit lists at 5 unique names joined by `, ` plus localized overflow suffix (`+{count} more` / `+{count} autres`). |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `capabilityDetailCredits = 'capability.detail.credits'`. |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_storage_keys.dart` | `OpenfinStorageKeys` | Update Dartdoc on `mediaDetailPreferences` (key string unchanged for backward compatibility). |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/preferences/media_detail_display_preferences.dart` | `MediaDetailDisplayPreferences` | Add `showCreditsCrew`, `showCreditsStudios`, `showCreditsCast` (all default `true`), update `copyWith`, `==`, `hashCode`, `toString`. |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/preferences/update_media_detail_preferences_request.dart` | `UpdateMediaDetailPreferencesRequest` | Add optional `showCreditsCrew`, `showCreditsStudios`, `showCreditsCast` and update `hasChanges`, `==`, `hashCode`, `toString`. |
| MODIFY | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/preferences/persistent_media_detail_preferences_service.dart` | `PersistentMediaDetailPreferencesService` | Persist & backward-compatibly hydrate `showCreditsCrew`, `showCreditsStudios`, `showCreditsCast` (absent keys default to `true`, non-bool triggers recovery). |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_media_detail.dart` | `JellyfinMediaDetail` | Add `final MediaCredits credits` (default `MediaCredits.empty`), update `copyWith`, `==`, `hashCode`. |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/seerr/seerr_media_detail.dart` | `SeerrMediaDetail` | Add `final MediaCredits credits` (default `MediaCredits.empty`), update `==`, `hashCode`. |
| MODIFY | `openfin_core` | `packages/openfin_core/lib/openfin_core.dart` | *(barrel)* | Export all 6 new `src/domain/models/detail/*` files. |
| MODIFY | `openfin_core` | `packages/openfin_core/README.md` | *(docs)* | Document `MediaCredits` models, `capability.detail.credits`, and extended `MediaDetailDisplayPreferences`. |
| CREATE | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_person_dto.dart` | `JellyfinPersonDto` | Raw DTO for Jellyfin `People[]` entries (`Id`, `Name`, `Role`, `Type`, `PrimaryImageTag`) with defensive `tryFromJson`. |
| CREATE | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_media_credits_mapper.dart` | `JellyfinMediaCreditsMapper` | Maps Jellyfin `People[]` + `Studios[]` into normalized `MediaCredits` (Movie Directors vs Series Creators→Directors fallback, Writers, Studios, Actor cast with portrait URLs, dedup, cap-at-20). |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_media_detail_dto.dart` | `JellyfinMediaDetailDto` | Parse `People[]` (`List<JellyfinPersonDto>`) and `Studios[].Name` (`List<String>`). |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_image_url_builder.dart` | `JellyfinImageUrlBuilder` | Add `buildPersonPortraitUrl(...)` (`defaultPersonPortraitMaxWidth = 300`, `defaultPersonPortraitQuality = 85`) emitting reverse-proxy subpath-safe URL ONLY when both `personId` and `primaryImageTag` are non-empty. |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_media_detail_mapper.dart` | `JellyfinMediaDetailMapper` | Populate `JellyfinMediaDetail.credits` via `JellyfinMediaCreditsMapper.toDomain(...)`. |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_media_detail_service.dart` | `DioJellyfinMediaDetailService` | Append `,People,Studios` to `_detailFields`. |
| MODIFY | `openfin_connector_jellyfin` | `packages/openfin_connector_jellyfin/README.md` | *(docs)* | Document `People`/`Studios` field hydration and person portrait URL resolution. |
| CREATE | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/dtos/seerr_cast_member_dto.dart` | `SeerrCastMemberDto` | Raw DTO for Seerr `credits.cast[]` entries (`id`, `name`, `character`, `profilePath`, `order`) with defensive `tryFromJson`. |
| CREATE | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/dtos/seerr_crew_member_dto.dart` | `SeerrCrewMemberDto` | Raw DTO for Seerr `credits.crew[]` entries (`id`, `name`, `job`) with defensive `tryFromJson`. |
| CREATE | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/mappers/seerr_media_credits_mapper.dart` | `SeerrMediaCreditsMapper` | Maps Seerr `createdBy`, `networks`, `productionCompanies`, and `credits.{cast,crew}` into `MediaCredits` (Movie Directors, TV Creators→Crew Creator/Showrunner→Director fallback, Writers Screenplay/Writer before Story, TV Networks→Production Companies fallback, order-sorted cast with `w185` / proxy portrait URLs, dedup, cap-at-20). |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/dtos/seerr_media_detail_dto.dart` | `SeerrMediaDetailDto` | Parse `createdBy[].name`, `networks[].name`, `productionCompanies[].name`, `credits.crew[]`, and `credits.cast[]`. |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/mappers/seerr_catalogue_item_mapper.dart` | `SeerrCatalogueItemMapper` | Add `static const String tmdbProfileBaseUrl = 'https://image.tmdb.org/t/p/w185'`. |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/mappers/seerr_media_detail_mapper.dart` | `SeerrMediaDetailMapper` | Populate `SeerrMediaDetail.credits` via `SeerrMediaCreditsMapper.toDomain(...)`. |
| MODIFY | `openfin_connector_seerr` | `packages/openfin_connector_seerr/README.md` | *(docs)* | Document Seerr credits/cast/studios/networks mapping and `w185`/proxy portrait URL resolution. |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/person_initials_extractor.dart` | `PersonInitialsExtractor` | Pure Unicode-aware extractor deriving up to 2 uppercase initials from a person name (returning `null` when no letter characters exist so portrait falls back to silhouette icon). |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_credit_row_data.dart` | `MediaDetailCreditRowData` | Immutable pure-UI descriptor for one Key Credit row (`label`, `value`, optional `semanticsLabel`). |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_cast_member_data.dart` | `MediaDetailCastMemberData` | Immutable pure-UI descriptor for one cast card (`memberKey`, `name`, optional `role`, optional `profileImageUrl`, `semanticsLabel`). |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_credits_section_data.dart` | `MediaDetailCreditsSectionData` | Immutable pure-UI section descriptor combining `creditRows`, optional `castSectionTitle`, and `castMembers`. |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_credit_row_widget.dart` | `MediaDetailCreditRowWidget` | Reusable zero-blur compact Key Credit row (`Text.rich` with label + wrapping value and accessible `Semantics`). |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_key_credits_block_widget.dart` | `MediaDetailKeyCreditsBlockWidget` | Reusable zero-blur subtle-tinted Glass container grouping non-empty `MediaDetailCreditRowWidget` rows (collapses to `SizedBox.shrink()` when empty). |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_cast_portrait_widget.dart` | `MediaDetailCastPortraitWidget` | Reusable zero-blur `2:3` portrait frame rendering `Image.network` (`Alignment.topCenter`) with lightweight glass-tinted initials / silhouette icon fallback respecting Reduced Transparency. |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_cast_card_widget.dart` | `MediaDetailCastCardWidget` | Reusable zero-blur uniform cast card combining `MediaDetailCastPortraitWidget`, actor name (max 2 lines ellipsis), optional character role (max 2 lines ellipsis, omitted when absent), and `Semantics`. |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_cast_rail_widget.dart` | `MediaDetailCastRailWidget` | Reusable zero-blur horizontal scrolling cast rail with `GlassSectionHeaderWidget` and text-scaler-aware uniform card height. |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_credits_section_widget.dart` | `MediaDetailCreditsSectionWidget` | Composes `MediaDetailKeyCreditsBlockWidget` and `MediaDetailCastRailWidget` with zero extra vertical spacing when either/both are absent. |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_contract.dart` | `MediaDetailContract` | Add optional `final MediaDetailCreditsSectionData? creditsSection`. |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media_detail/standard_poster_media_detail_widget.dart` | `StandardPosterMediaDetailWidget` | Render `MediaDetailCreditsSectionWidget` directly below Synopsis/Pills and strictly before Seasons/Episodes (omitted with zero gap when null/empty). |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/lib/openfin_design_system.dart` | *(barrel)* | Export all 10 new `src/components/media_detail/*` files. |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/README.md` | *(docs)* | Document new Media Detail credits & cast pure-UI components. |
| CREATE | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/widgets/detail/library_media_credits_contract_mapper.dart` | `LibraryMediaCreditsContractMapper` | Maps `MediaCredits`, `MediaDetailDisplayPreferences`, `isCreditsCapabilityEnabled`, and `FeatureLibraryLocalizations` into `MediaDetailCreditsSectionData?`. |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/providers/library_feature_flags_provider.dart` | `libraryFeatureFlagsProvider` | Add `bool isDetailCreditsEnabled` (default `true`) to the reactive flag record. |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/pages/library_module_page.dart` | `LibraryModulePage` | Update `libraryFeatureFlagsProvider` record type annotation. |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/providers/library_notifier.dart` | `LibraryNotifier` | Update `libraryFeatureFlagsProvider` record type annotation. |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/providers/library_media_detail_notifier.dart` | `LibraryMediaDetailNotifier` | Update `libraryFeatureFlagsProvider.select(...)` record type annotation. |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/widgets/detail/library_media_detail_contract_mapper.dart` | `LibraryMediaDetailContractMapper` | Accept `bool isCreditsEnabled = true` and populate `MediaDetailContract.creditsSection` via `LibraryMediaCreditsContractMapper`. |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/widgets/detail/library_media_detail_container_widget.dart` | `LibraryMediaDetailContainerWidget` | Pass `isCreditsEnabled: libraryFlags.isDetailCreditsEnabled` into `LibraryMediaDetailContractMapper.mapToContract(...)`. |
| MODIFY | `feature_library/l10n` | `packages/features/feature_library/lib/src/l10n/app_en.arb`, `app_fr.arb` (+ generated files) | `FeatureLibraryLocalizations` | Add EN + FR singular/plural credit labels, overflow suffix, Cast heading, and accessible cast role semantics. |
| MODIFY | `feature_library` | `packages/features/feature_library/README.md` | *(docs)* | Document `capability.detail.credits` gating and credits contract mapping. |
| CREATE | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/detail/catalogue_media_credits_contract_mapper.dart` | `CatalogueMediaCreditsContractMapper` | Maps `MediaCredits`, `MediaDetailDisplayPreferences`, `isCreditsCapabilityEnabled`, and `FeatureCatalogueLocalizations` into `MediaDetailCreditsSectionData?`. |
| MODIFY | `feature_catalogue/domain` | `packages/features/feature_catalogue/lib/src/domain/catalogue_feature_flags_state.dart` | `CatalogueFeatureFlagsState` | Add `final bool isDetailCreditsEnabled` (default `true`), update `==` and `hashCode`. |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/detail/catalogue_media_detail_contract_mapper.dart` | `CatalogueMediaDetailContractMapper` | Accept `bool isCreditsEnabled = true` and populate `MediaDetailContract.creditsSection` via `CatalogueMediaCreditsContractMapper`. |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/detail/catalogue_media_detail_container_widget.dart` | `CatalogueMediaDetailContainerWidget` | Pass `isCreditsEnabled: flags.isDetailCreditsEnabled` into `CatalogueMediaDetailContractMapper.mapToContract(...)`. |
| MODIFY | `feature_catalogue/l10n` | `packages/features/feature_catalogue/lib/src/l10n/app_en.arb`, `app_fr.arb` (+ generated files) | `FeatureCatalogueLocalizations` | Add EN + FR singular/plural credit labels, overflow suffix, Cast heading, and accessible cast role semantics. |
| MODIFY | `feature_catalogue` | `packages/features/feature_catalogue/README.md` | *(docs)* | Document `capability.detail.credits` gating and credits contract mapping. |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/components/media_detail_credits_toggle_list_widget.dart` | `MediaDetailCreditsToggleListWidget` | Reusable Settings section exposing the 3 live credits visibility switches (`showCreditsCrew`, `showCreditsStudios`, `showCreditsCast`), locking switches and showing a localized hint banner when `capability.detail.credits` is OFF. |
| MODIFY | `feature_settings/module` | `packages/features/feature_settings/lib/src/module/settings_module_manifest.dart` | `SettingsModuleManifest` | Register `FeatureFlagIds.capabilityDetailCredits` (`scope: capability`, `lifecycle: permanent`, `defaultEnabled: true`). |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Resolve EN + FR title & description for `capability.detail.credits`. |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/components/settings_components_media_detail_tab_widget.dart` | `SettingsComponentsMediaDetailTabWidget` | Mount `MediaDetailCreditsToggleListWidget` inside the Media Detail customization tab (Reset to Defaults automatically covers all 13 toggles via `MediaDetailDisplayPreferences.defaults`). |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb`, `app_fr.arb` (+ generated files) | `FeatureSettingsLocalizations` | Add EN + FR flag strings, Credits & Cast section strings, disabled capability hint, 3 toggle titles/subtitles, and updated Reset dialog copy. |
| MODIFY | `feature_settings` | `packages/features/feature_settings/README.md` | *(docs)* | Document `capability.detail.credits` and Media Detail credits toggles. |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Bridge `effectiveFlags[FeatureFlagIds.capabilityDetailCredits] ?? true` into `libraryFeatureFlagsProvider` and `catalogueFeatureFlagsProvider`. |

---

## 4. Plugins, Feature Flags & UI Slots

- **Registered Feature Flag:**
  - `FeatureFlagIds.capabilityDetailCredits = 'capability.detail.credits'`
  - **Scope:** `FeatureFlagScope.capability`
  - **Lifecycle:** `FeatureFlagLifecycle.permanent`
  - **Default:** `defaultEnabled: true`
  - **Depends on:** None (applies uniformly to both Library and Catalogue Media Detail views).
  - **Registration:** `SettingsModuleManifest.buildDescriptor().featureFlags` (automatically surfaced in **Settings → Modules & Feature Flags → Sections** and covered by Reset Feature Flags to Defaults).
- **Reactive Hot-Toggle Wiring:**
  - `OpenfinMobileBootstrap` watches `featureFlagsProvider` and injects `isDetailCreditsEnabled` into both `libraryFeatureFlagsProvider` and `catalogueFeatureFlagsProvider`.
  - Flipping `capability.detail.credits` OFF immediately:
    1. Causes `LibraryMediaCreditsContractMapper` and `CatalogueMediaCreditsContractMapper` to return `null` so `StandardPosterMediaDetailWidget` omits the entire credits block and cast rail with zero vertical gap (zero network refetch needed).
    2. Locks all 3 switches inside `MediaDetailCreditsToggleListWidget` (`onChanged: null`, effective `value: false`) while preserving the user's underlying `MediaDetailDisplayPreferences` values and displaying a localized `GlassNoticeBannerWidget` hint explaining how to re-enable the capability.
  - Flipping `capability.detail.credits` ON immediately restores credits according to the user's saved `showCreditsCrew`, `showCreditsStudios`, and `showCreditsCast` preferences.
- **UI Slots & Error Boundary:**
  - Rendered inside `StandardPosterMediaDetailWidget` under `ComponentSlotIds.mediaDetail`, which is already wrapped in `ComponentVariantHostWidget` → `ModuleErrorBoundaryWidget` in both `LibraryMediaDetailContainerWidget` and `CatalogueMediaDetailContainerWidget`.
  - **Offline / Missing Metadata Resilience:** Missing/malformed `People`, `Studios`, `createdBy`, `networks`, `productionCompanies`, or `credits` JSON fields yield empty lists without throwing; failed or absent portrait URLs seamlessly fall back to glass-tinted initials or person silhouette icons without issuing 404 requests when Jellyfin `Id` or `PrimaryImageTag` is absent.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

- **Design System Primitives Reused:**
  - `OpenfinSpacing`, `OpenfinRadius`, `OpenfinTypography`, `OpenfinBreakpoint`, `OpenfinGlassThemeExtension` (`subtleSurface.resolveFillColor` & `resolveBorderColor`), `context.isReducedTransparencyActive`, `GlassSectionHeaderWidget`, `GlassNoticeBannerWidget`, `GlassSwitchTileWidget`.
- **New Reusable Widgets Extracted (`>= 3` Occurrences or Non-Unique Vocation — Zero `Widget _build...()` Helpers):**
  - Placed in `packages/openfin_design_system/lib/src/components/media_detail/` (domain-agnostic, cross-feature):
    1. `MediaDetailCreditRowWidget` (repeated up to 3 times per screen: Primary Creative Lead, Writers, Studios/Networks; shared by Library & Catalogue).
    2. `MediaDetailKeyCreditsBlockWidget` (non-unique glass metadata group shared by Library & Catalogue).
    3. `MediaDetailCastPortraitWidget` (non-unique portrait surface with initials/silhouette fallback; reusable across all cast cards and future Person views).
    4. `MediaDetailCastCardWidget` (repeated up to 20 times in the horizontal cast rail).
    5. `MediaDetailCastRailWidget` (non-unique horizontal cast rail shared by Library & Catalogue).
    6. `MediaDetailCreditsSectionWidget` (unified section composer used by `StandardPosterMediaDetailWidget` and future detail layout variants).
  - Placed in `packages/features/feature_settings/lib/src/presentation/widgets/components/` (feature-specific Settings control):
    7. `MediaDetailCreditsToggleListWidget` (self-contained reactive Settings section mirroring `MediaDetailPillsToggleListWidget` and `MediaDetailTrailerSettingsSectionWidget`).
- **Blur Budget & Accessibility Check:**
  - **Zero `BackdropFilter` layers** inside any new credits, portrait, cast card, or Settings toggle widget (strictly respects the `<= 2` GPU blur layer budget inside scrolling content).
  - **Reduced Transparency Mode:** `MediaDetailKeyCreditsBlockWidget`, `MediaDetailCastCardWidget`, and `MediaDetailCastPortraitWidget` all resolve fill/border colors via `glassTheme.subtleSurface.resolveFillColor/resolveBorderColor(isReducedTransparencyActive: context.isReducedTransparencyActive)`.
  - **Accessible Text Scaling:** `MediaDetailCastRailWidget` computes uniform rail height dynamically from portrait height + `MediaQuery.textScalerOf(context).scale(...)` footer allowance so 2-line actor names + 2-line character roles never trigger `RenderFlex` overflow at large OS font scales.
  - **Screen-Reader Semantics:** Every `MediaDetailCreditRowWidget` announces `"{label}: {value}"`; every `MediaDetailCastCardWidget` announces `"{actor} as {role}"` / `"{actor} dans le rôle de {role}"` (or `"{actor}"` when role is absent).
- **New & Updated l10n Keys (EN + FR):**

  **`feature_library` (`app_en.arb` / `app_fr.arb`):**
  | Key | English (`en`) | French (`fr`) |
  | :--- | :--- | :--- |
  | `libraryDetailCreditsDirectorLabel` | `{count, plural, =1{Director} other{Directors}}` | `{count, plural, =1{Réalisateur} other{Réalisateurs}}` |
  | `libraryDetailCreditsCreatorLabel` | `{count, plural, =1{Creator} other{Creators}}` | `{count, plural, =1{Créateur} other{Créateurs}}` |
  | `libraryDetailCreditsWriterLabel` | `{count, plural, =1{Writer} other{Writers}}` | `{count, plural, =1{Scénariste} other{Scénaristes}}` |
  | `libraryDetailCreditsStudioLabel` | `{count, plural, =1{Studio} other{Studios}}` | `{count, plural, =1{Studio} other{Studios}}` |
  | `libraryDetailCreditsNetworkLabel` | `{count, plural, =1{Network} other{Networks}}` | `{count, plural, =1{Chaîne} other{Chaînes}}` |
  | `libraryDetailCreditsOverflowMore` | `+{count} more` | `+{count} autres` |
  | `libraryDetailCreditsCastTitle` | `Cast` | `Distribution` |
  | `libraryDetailCreditsCastRoleSemantics` | `{actor} as {role}` | `{actor} dans le rôle de {role}` |

  **`feature_catalogue` (`app_en.arb` / `app_fr.arb`):**
  | Key | English (`en`) | French (`fr`) |
  | :--- | :--- | :--- |
  | `catalogueDetailCreditsDirectorLabel` | `{count, plural, =1{Director} other{Directors}}` | `{count, plural, =1{Réalisateur} other{Réalisateurs}}` |
  | `catalogueDetailCreditsCreatorLabel` | `{count, plural, =1{Creator} other{Creators}}` | `{count, plural, =1{Créateur} other{Créateurs}}` |
  | `catalogueDetailCreditsWriterLabel` | `{count, plural, =1{Writer} other{Writers}}` | `{count, plural, =1{Scénariste} other{Scénaristes}}` |
  | `catalogueDetailCreditsStudioLabel` | `{count, plural, =1{Studio} other{Studios}}` | `{count, plural, =1{Studio} other{Studios}}` |
  | `catalogueDetailCreditsNetworkLabel` | `{count, plural, =1{Network} other{Networks}}` | `{count, plural, =1{Chaîne} other{Chaînes}}` |
  | `catalogueDetailCreditsOverflowMore` | `+{count} more` | `+{count} autres` |
  | `catalogueDetailCreditsCastTitle` | `Cast` | `Distribution` |
  | `catalogueDetailCreditsCastRoleSemantics` | `{actor} as {role}` | `{actor} dans le rôle de {role}` |

  **`feature_settings` (`app_en.arb` / `app_fr.arb`):**
  | Key | English (`en`) | French (`fr`) |
  | :--- | :--- | :--- |
  | `flagCapabilityDetailCreditsTitle` | `Media Detail Credits & Cast` | `Crédits et distribution (détails média)` |
  | `flagCapabilityDetailCreditsDescription` | `Displays directors, creators, writers, studios or networks, and the horizontal cast rail inside Movie and Series detail views.` | `Affiche les réalisateurs, créateurs, scénaristes, studios ou chaînes ainsi que le rail horizontal de la distribution dans les vues de détail des films et séries.` |
  | `mediaDetailCreditsSectionTitle` | `Credits & Cast` | `Crédits et distribution` |
  | `mediaDetailCreditsSectionSubtitle` | `Choose which credits and cast sections appear below the synopsis on Media Detail screens.` | `Choisissez les sections de crédits et de distribution affichées sous le synopsis dans les écrans de détail.` |
  | `settingsMediaDetailCreditsCapabilityDisabledHint` | `Enable Media Detail Credits & Cast in Modules & Feature Flags to customize these sections.` | `Activez Crédits et distribution (détails média) dans Modules et fonctionnalités pour personnaliser ces sections.` |
  | `mediaDetailCreditsCrewTitle` | `Directors, Creators & Writers` | `Réalisateurs, créateurs et scénaristes` |
  | `mediaDetailCreditsCrewSubtitle` | `Show movie directors, series creators, and writers.` | `Afficher les réalisateurs de films, créateurs de séries et scénaristes.` |
  | `mediaDetailCreditsStudiosTitle` | `Studios & Networks` | `Studios et chaînes` |
  | `mediaDetailCreditsStudiosSubtitle` | `Show production studios and television networks.` | `Afficher les studios de production et les chaînes de télévision.` |
  | `mediaDetailCreditsCastTitle` | `Cast` | `Distribution` |
  | `mediaDetailCreditsCastSubtitle` | `Show the horizontal cast rail with actor portraits and character roles.` | `Afficher le rail horizontal de la distribution avec portraits et rôles.` |
  | `componentsMediaDetailResetDialogMessage` *(updated)* | Update EN + FR confirmation copy to mention credits & cast toggles alongside metadata pills, trailer autoplay, and layout variant. | *(FR counterpart updated in sync)* |

---

## 6. Documentation Plan

- **Package `README.md` Updates:**
  - `packages/openfin_core/README.md`
  - `packages/openfin_connector_jellyfin/README.md`
  - `packages/openfin_connector_seerr/README.md`
  - `packages/openfin_design_system/README.md`
  - `packages/features/feature_library/README.md`
  - `packages/features/feature_catalogue/README.md`
  - `packages/features/feature_settings/README.md`
- **Public Dartdoc (`///`):** Mandatory on every new class, enum, enum value, constructor, field, getter, and method across all touched packages.
- **Complex Logic Requiring Detailed Inline Comments (`// WHY:`):**
  1. `SeerrMediaCreditsMapper`: Stable `order`-ascending sort with `null` orders placed after ordered entries preserving original server order; TV Creator (`createdBy` → crew `Creator`/`Showrunner` → `Director`) fallback chain; Writer job prioritization (`Screenplay` & `Writer` before `Story`); TV `networks` → `productionCompanies` fallback.
  2. `JellyfinMediaCreditsMapper` & `JellyfinImageUrlBuilder.buildPersonPortraitUrl`: Why both `Id` and `PrimaryImageTag` must be non-empty before emitting a portrait URL (avoids guaranteed 404 requests) and subpath preservation via trailing slash + `Uri.resolve`.
  3. `MediaCreditsNormalizer`: Why case-insensitive deduplication preserves first-seen capitalization and why cast deduplication prioritizes person `id` before normalized lowercase trimmed `name`.
  4. `PersistentMediaDetailPreferencesService`: Backward-compatible deserialization defaulting absent credit keys to `true` while rejecting non-boolean values as corruption.
  5. `MediaDetailCastRailWidget`: Text-scaler-aware horizontal rail height calculation preventing `RenderFlex` overflow at large OS accessibility font sizes.
  6. `MediaDetailCreditsToggleListWidget`: Why locking switches displays effective OFF state when `capability.detail.credits` is disabled without erasing the user's saved `MediaDetailDisplayPreferences`.

---

## 7. Targeted Test Plan

All test files mirror `lib/src/...`, use `<TestedClassName>Test` root groups, concise `<method>_[<case>_]<expectedResult>` test names, and explicit `// Context:` + `// Expected result:` comments above every test.

### Unit Tests

1. **`packages/openfin_core/test/domain/models/detail/media_credits_normalizer_test.dart`** (`MediaCreditsNormalizerTest`)
   - `deduplicateNames_caseInsensitiveDuplicates_preservesFirstCapitalizationAndOrder`
   - `deduplicateNames_blankAndWhitespaceEntries_trimsAndOmitsEmpty`
   - `deduplicateAndCapCast_duplicatePersonIds_keepsFirstOccurrence`
   - `deduplicateAndCapCast_missingIdDuplicateNames_deduplicatesCaseInsensitively`
   - `deduplicateAndCapCast_moreThanTwentyMembers_capsAtTwenty`
2. **`packages/openfin_core/test/domain/models/detail/media_credits_text_formatter_test.dart`** (`MediaCreditsTextFormatterTest`)
   - `formatNames_fiveOrFewerNames_joinsWithCommaAndNoOverflow`
   - `formatNames_moreThanFiveNames_capsAtFiveAndAppendsOverflowSuffix`
3. **`packages/openfin_core/test/data/services/preferences/persistent_media_detail_preferences_service_test.dart`** *(extended)*
   - `getMediaDetailPreferences_legacyTenKeyPayload_defaultsCreditsTogglesToTrue`
   - `updateMediaDetailPreferences_creditsToggles_persistsIndependently`
   - `resetMediaDetailPreferences_modifiedCreditsToggles_restoresAllThirteenDefaults`
   - `getMediaDetailPreferences_nonBooleanCreditsField_recoversToDefaultsWithPartialSuccess`
4. **`packages/openfin_connector_jellyfin/test/data/mappers/jellyfin_media_credits_mapper_test.dart`** (`JellyfinMediaCreditsMapperTest`)
   - `toDomain_movieWithPeopleAndStudios_mapsDirectorsWritersStudiosAndCast`
   - `toDomain_seriesWithCreators_prefersCreatorsOverDirectors`
   - `toDomain_seriesWithoutCreators_fallsBackToDirectorsRole`
   - `toDomain_actorMissingIdOrImageTag_omitsPortraitUrl`
   - `toDomain_actorWithIdAndImageTagUnderReverseProxySubpath_buildsSubpathSafePortraitUrl`
   - `toDomain_duplicateNamesAndOverTwentyActors_deduplicatesAndCapsCastAtTwenty`
5. **`packages/openfin_connector_jellyfin/test/data/services/dio_jellyfin_media_detail_service_test.dart`** *(extended)*
   - `getMediaDetail_requestsPeopleAndStudiosFields_andHydratesCredits`
6. **`packages/openfin_connector_seerr/test/data/mappers/seerr_media_credits_mapper_test.dart`** (`SeerrMediaCreditsMapperTest`)
   - `toDomain_movieWithCrewCastAndProductionCompanies_mapsDirectorsPrioritizedWritersStudiosAndOrderedCast`
   - `toDomain_tvWithCreatedByAndNetworks_mapsCreatorsAndNetworks`
   - `toDomain_tvWithoutCreatedBy_fallsBackToCrewShowrunnerThenDirector`
   - `toDomain_tvWithoutNetworks_fallsBackToProductionCompaniesAsStudios`
   - `toDomain_castWithNullOrdersAndTies_placesNullOrdersLastPreservingServerOrder`
   - `toDomain_profilePaths_resolvesTmdbW185AndSelfHostedImageProxyUrls`
   - `toDomain_duplicateCastAndOverTwentyEntries_deduplicatesAndCapsAtTwenty`
7. **`packages/openfin_connector_seerr/test/data/mappers/seerr_media_detail_mapper_test.dart`** *(extended)*
   - `toDomain_fullDetailPayload_attachesMappedCredits`
8. **`packages/openfin_design_system/test/components/media_detail/person_initials_extractor_test.dart`** (`PersonInitialsExtractorTest`)
   - `extractInitials_multiWordName_returnsTwoUppercaseInitials`
   - `extractInitials_singleWordName_returnsSingleUppercaseInitial`
   - `extractInitials_punctuationOrBlankName_returnsNull`
9. **`packages/features/feature_library/test/presentation/widgets/detail/library_media_credits_contract_mapper_test.dart`** (`LibraryMediaCreditsContractMapperTest`)
   - `mapToSectionData_capabilityDisabled_returnsNull`
   - `mapToSectionData_singularAndPluralCounts_resolvesEnAndFrLabelsAndOverflow`
   - `mapToSectionData_individualPreferencesOff_omitsOnlyDisabledSubsections`
   - `mapToSectionData_castWithAndWithoutRole_buildsAccessibleRoleSemantics`
10. **`packages/features/feature_catalogue/test/presentation/widgets/detail/catalogue_media_credits_contract_mapper_test.dart`** (`CatalogueMediaCreditsContractMapperTest`)
    - `mapToSectionData_capabilityDisabled_returnsNull`
    - `mapToSectionData_tvNetworksAndCreators_resolvesSingularPluralEnAndFrLabels`
    - `mapToSectionData_individualPreferencesOff_omitsOnlyDisabledSubsections`
    - `mapToSectionData_castWithAndWithoutRole_buildsAccessibleRoleSemantics`
11. **`packages/features/feature_settings/test/l10n/feature_flag_label_resolver_test.dart`** *(extended)*
    - Verify EN + FR title and description resolution for `FeatureFlagIds.capabilityDetailCredits`.

### Widget Tests

1. **`packages/openfin_design_system/test/components/media_detail/media_detail_credits_section_widget_test.dart`** (`MediaDetailCreditsSectionWidgetTest`)
   - `build_keyCreditsAndCast_rendersRowsRailAndAccessibleSemanticsWithZeroBackdropFilter`
   - `build_missingPortraitUrl_rendersInitialsOrSilhouetteFallbackUnderReducedTransparency`
   - `build_castWithoutRole_omitsRoleTextAndMaintainsUniformHeightAtLargeTextScale`
   - `build_emptySection_collapsesToSizedBoxShrink`
2. **`packages/openfin_design_system/test/components/media_detail/standard_poster_media_detail_widget_test.dart`** *(extended)*
   - `build_seriesWithCredits_placesCreditsAfterPillsAndBeforeEpisodesSection`
   - `build_nullOrEmptyCredits_rendersNoCreditsWidgetOrExtraGap`
3. **`packages/features/feature_library/test/presentation/widgets/detail/library_media_detail_container_widget_test.dart`** *(extended — also update existing `libraryFeatureFlagsProvider` record overrides in `library_module_page_test.dart`, `library_notifier_test.dart`, `library_media_detail_notifier_test.dart`)*
   - `build_hotToggleCapabilityDetailCreditsOff_hidesCreditsSectionLive`
   - `build_toggleCreditsDisplayPreferences_updatesRenderedSubsectionsLive`
4. **`packages/features/feature_catalogue/test/presentation/widgets/detail/catalogue_media_detail_container_widget_test.dart`** *(extended)*
   - `build_hotToggleCapabilityDetailCreditsOff_hidesCreditsSectionLive`
5. **`packages/features/feature_settings/test/presentation/widgets/components/settings_components_media_detail_tab_widget_test.dart`** *(extended)*
   - `creditsToggles_capabilityEnabled_areInteractiveAndUpdatePreferencesIndependently`
   - `creditsToggles_capabilityDisabled_locksAllThreeSwitchesAndShowsHint`
   - `resetToDefaults_modifiedCreditsToggles_restoresAllThreeSwitchesToEnabled`

---

## 8. Execution Order

1. **Step 1 — `openfin_core` Contracts & Persistence:** Create the 6 `domain/models/detail/*` files; update `FeatureFlagIds`, `MediaDetailDisplayPreferences`, `UpdateMediaDetailPreferencesRequest`, `PersistentMediaDetailPreferencesService`, `JellyfinMediaDetail`, `SeerrMediaDetail`, `openfin_core.dart`, and `README.md`.
2. **Step 2 — Connectors (`openfin_connector_jellyfin` & `openfin_connector_seerr`):** Implement `JellyfinPersonDto`, `JellyfinMediaCreditsMapper`, `JellyfinImageUrlBuilder.buildPersonPortraitUrl`, `DioJellyfinMediaDetailService` (`People,Studios`), `SeerrCastMemberDto`, `SeerrCrewMemberDto`, `SeerrMediaCreditsMapper`, `SeerrCatalogueItemMapper.tmdbProfileBaseUrl`, and both detail DTO/mapper updates + READMEs.
3. **Step 3 — Design System (`openfin_design_system`):** Implement `PersonInitialsExtractor`, pure-UI credits data models, zero-blur credits & cast widgets, `MediaDetailContract.creditsSection`, `StandardPosterMediaDetailWidget` placement (below Synopsis/Pills, before Seasons/Episodes), barrel exports, and `README.md`.
4. **Step 4 — Features (`feature_library`, `feature_catalogue`, `feature_settings`):** Add EN + FR ARB keys & regenerate `gen-l10n`; wire `LibraryMediaCreditsContractMapper` & `libraryFeatureFlagsProvider`; wire `CatalogueMediaCreditsContractMapper` & `CatalogueFeatureFlagsState`; register `capability.detail.credits` in `SettingsModuleManifest` + `FeatureFlagLabelResolver`; build `MediaDetailCreditsToggleListWidget` and integrate into `SettingsComponentsMediaDetailTabWidget`; update package READMEs.
5. **Step 5 — App Composition Root (`apps/openfin_mobile`):** Wire `FeatureFlagIds.capabilityDetailCredits` in `OpenfinMobileBootstrap` overrides for `libraryFeatureFlagsProvider` and `catalogueFeatureFlagsProvider`.
6. **Step 6 — Tests & Verification Gate:** Implement all unit & widget tests listed in §7, run `dart format --output=none --set-exit-if-changed .`, `melos run analyze`, `melos run test`, and verify package dependency boundaries.

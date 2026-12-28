# Implementation Plan — Bootstrap `apps/openfin_tv` Shell, D-Pad Focus System & 10-Foot Glass Navigation Rail (#61)

> Linked GitHub Issue: `#61` — Lot 1 of Openfin's Phase 5 Android TV / Google TV / Amazon Fire TV expansion.

---

## 1. Architectural Impact & Dependencies

### 1.1 Packages Created / Modified
- **Created:**
  - `apps/openfin_tv` — Dedicated 10-foot Android TV / Google TV / Amazon Fire TV (Fire OS 7+ / Android API 28+) Flutter composition shell (`applicationId: com.openfin.openfin_tv`), zero Google Play Services, zero Cast SDK, zero Camera permission, and zero mobile-only plugins.
- **Modified:**
  - Root `pubspec.yaml` — Register `apps/openfin_tv` in the Melos 8 `workspace:` list.
  - `packages/openfin_core` — Add `OpenfinAppPlatform` enum, platform-scoped `FeatureFlagDefinition` / `FeatureFlagState` / `PersistentFeatureFlagService` evaluation, `tv.feature.overscan_safe_area` & `tv.feature.collapsible_navigation_rail` flag IDs, `featureFlagUnsupportedOnPlatform` error contract, and `WireguardImportMethod` capability seam on `WireguardProfileImportService`.
  - `packages/openfin_design_system` — Add unified 10-foot D-Pad focus system (`OpenfinFocusTokens`, `OpenfinFormFactor`, `OpenfinLayoutScope`, `GlassFocusFrameWidget`), `GlassNavigationRailWidget` + `GlassNavigationRailItemWidget`, `GlassTvOverscanFrameWidget`, `AdaptiveDetailPresentationMode.fullscreen` + focus restoration in `AdaptiveExpandableDetailScaffold`, D-Pad Refresh control in `GlassBrowseTopControlBarWidget`, and focus upgrades across shared interactive Glass widgets & dialogs.
  - `packages/openfin_player` — Make the YouTube embed `Referer` header configurable (`YoutubeEmbedScriptBuilder.tvRefererHeaderValue`, `YoutubeIframePlayerEngine`, `HybridTrailerPlayerEngine`, `HybridTrailerPlayerEngineFactory`) so TV sends `https://com.openfin.openfin_tv/` while mobile keeps `https://com.openfin.openfin_mobile/`.
  - `packages/features/feature_player` — Reclassify `player.feature.cast` and `player.feature.cast_vpn_relay` as `OpenfinAppPlatform.mobileOnly`.
  - `packages/features/feature_catalogue` — Use fullscreen Media Detail (`AdaptiveDetailPresentationMode.fullscreen`) on TV form factor and wire the D-Pad-accessible Refresh control across `Movies`, `Series`, and `For You` tabs (+ EN/FR `l10n`).
  - `packages/features/feature_library` — Use fullscreen Media Detail (`AdaptiveDetailPresentationMode.fullscreen`) on TV form factor and wire the D-Pad-accessible Refresh control across `Movies` and `Series` tabs (+ EN/FR `l10n`).
  - `packages/features/feature_settings` — Add `openfinAppPlatformProvider`, register TV-only capability flags (`tv.feature.overscan_safe_area`, `tv.feature.collapsible_navigation_rail`), filter Settings Modules & Sections tabs and `areAllDefaults` to active-platform flags, surface **TV Overscan Safe Area** in **Settings → Appearance & Language → Accessibility** strictly on TV, make `FeatureFlagTileWidget` single-stop D-Pad focusable, and update **Settings → Integrations → Network & VPN** (`WireguardSetupMethodsGridWidget`) to honor `WireguardProfileImportService.supportedImportMethods` (hiding `.conf` file picker & camera QR scan on TV while keeping all 4 on mobile + clean Lot 2 #62 extensibility seam) (+ EN/FR `l10n`).
  - `apps/openfin_mobile` — Explicitly wire `OpenfinAppPlatform.mobile` in `OpenfinMobileBootstrap`, implement `canPickConfigurationFile` & `supportedImportMethods` on `MobileWireguardProfileImportService`, and add the new error localization key (`errorFeatureFlagUnsupportedOnPlatform`) in EN + FR. Zero behavioral regressions.
  - Workspace build scripts & docs — Extend `tool/build_wireguard_native.ps1` and `tool/build_wireguard_native.sh` for 3 Android ABIs (`armeabi-v7a`, `arm64-v8a`, `x86_64`) targeting both `openfin_mobile` and `openfin_tv`, update `docs/BUILD.md`, and author `docs/adr/0016-android-tv-shell-dpad-focus-and-platform-scoped-feature-flags.md`.

### 1.2 Dependency Graph Check
- Confirmed 100% compliant with `.agents/rules/architecture.md` and `tool/verify_dependency_boundaries.dart`:
  - `openfin_core`: **0** internal Openfin dependencies, **0** Flutter/`dart:ui` imports.
  - `openfin_design_system`: **0** internal Openfin dependencies (`OpenfinFormFactor` / `OpenfinLayoutScope` stay strictly UI-layer primitives).
  - `openfin_player`: depends only on `openfin_core`.
  - `feature_catalogue`, `feature_library`, `feature_player`, `feature_settings`: depend only on `openfin_core` and `openfin_design_system` (zero horizontal `feature_*` → `feature_*` imports, zero concrete connectors/tunnels).
  - `apps/openfin_tv`: composition root only; depends on `packages/*` only (never on `apps/openfin_mobile`).
  - `apps/openfin_tv/pubspec.yaml` intentionally **omits** `mobile_scanner`, `screen_brightness`, and `file_picker`; Android Gradle intentionally **omits** `com.google.android.gms:play-services-cast-framework` and `androidx.mediarouter:mediarouter`.
  - `tool/verify_dependency_boundaries.dart` already auto-discovers `apps/*` and enforces zero sibling-app imports; no script changes needed.
  - `.gitignore` line 20 (`**/android/**/jniLibs/**/libopenfin_wg_netstack.*`) already ignores TV native `.so` binaries automatically.

### 1.3 ADR Required
- **Yes:** `docs/adr/0016-android-tv-shell-dpad-focus-and-platform-scoped-feature-flags.md`
  - Documents: dedicated `apps/openfin_tv` shell isolation (Fire OS 7+ / API 28+, zero GMS/Cast/Camera), unified 10-foot D-Pad focus system & layered `BACK` navigation, platform-scoped feature flags, multi-ABI WireGuard compilation (`armeabi-v7a`, `arm64-v8a`, `x86_64`), and the WireGuard import capability seam preparing Lot 2 (`#62`).

---

## 2. Core Contracts (Requests, Results & Capability Interfaces)

### 2.1 Platform-Scoped Feature Flag Contracts (`openfin_core`)
- **`OpenfinAppPlatform`** (`packages/openfin_core/lib/src/domain/models/feature_flags/openfin_app_platform.dart`):
  - Enum values: `mobile`, `tv`, `desktop`, `web`.
  - Constant sets: `OpenfinAppPlatform.all`, `OpenfinAppPlatform.mobileOnly`, `OpenfinAppPlatform.tvOnly`.
- **`FeatureFlagDefinition`** (modified):
  - Adds `final Set<OpenfinAppPlatform> supportedPlatforms;` (default `OpenfinAppPlatform.all`, stored unmodifiable).
  - Adds `bool supportsPlatform(OpenfinAppPlatform platform)`.
- **`FeatureFlagState`** (modified):
  - Adds `final bool isSupportedOnActivePlatform;` (default `true`).
  - Updates `bool get canToggle => isSupportedOnActivePlatform && !definition.isCoreRequired && !isLockedByParentDependency;`.
- **`PersistentFeatureFlagService`** (modified, implements `FeatureFlagService`):
  - Constructor adds `this.activePlatform = OpenfinAppPlatform.mobile`.
  - `getFeatureFlags(GetFeatureFlagsRequest request)` → `Future<CollectionResult<FeatureFlagState>>`:
    - Out-of-platform definitions ALWAYS resolve `storedEnabled: false`, `effectiveEnabled: false`, `isSupportedOnActivePlatform: false` even if persisted overrides contain `true` in `LocalKeyValueStore`.
    - Stale out-of-platform persisted keys are silently ignored during `_loadOverrides()` without emitting storage corruption errors.
  - `setFeatureFlag(SetFeatureFlagRequest request)` → `Future<CollectionResult<FeatureFlagState>>`:
    - Rejects attempts to mutate an out-of-platform flag with `ResultStatus.validationError` and `OpenfinError(code: OpenfinErrorCodes.featureFlagUnsupportedOnPlatform, localizationKey: OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform, ...)` without modifying storage.
  - `resetFeatureFlags(ResetFeatureFlagsRequest request)` → `Future<CollectionResult<FeatureFlagState>>`:
    - Unchanged contract; restores defaults and evaluates against `activePlatform`.

### 2.2 WireGuard Import Capability Seam (`openfin_core` — Lot 1 + Lot 2 `#62`)
- **`WireguardImportMethod`** (`packages/openfin_core/lib/src/domain/models/network/wireguard_import_method.dart`):
  - Enum values: `configFile`, `pasteConfig`, `qrCode`, `manualEntry`.
  - Explicitly designed so Lot 2 (`#62`) can add `phoneCompanion` without refactoring Lot 1 UI or breaking mobile flows.
- **`WireguardProfileImportService`** (modified):
  - Keeps `bool get canScanQrCode;`
  - Adds `bool get canPickConfigurationFile;`
  - Adds `Set<WireguardImportMethod> get supportedImportMethods;`
  - Existing Request/Result methods unchanged:
    - `pickConfigurationFile(PickWireguardConfigFileRequest request)` → `Future<ObjectResult<ImportedWireguardConfigPayload>>`
    - `scanQrCode(ScanWireguardQrCodeRequest request)` → `Future<ObjectResult<ImportedWireguardConfigPayload>>`
- **`UnsupportedWireguardProfileImportService`** (modified, wired in `apps/openfin_tv`):
  - `canPickConfigurationFile => false`, `canScanQrCode => false`.
  - `supportedImportMethods => const <WireguardImportMethod>{WireguardImportMethod.pasteConfig, WireguardImportMethod.manualEntry}`.
  - Programmatic `pickConfigurationFile` / `scanQrCode` calls return structured `ObjectResult.failure(...)` without throwing.

### 2.3 TV Player Device Control & Trailer Referer Contracts
- **`TvPlayerDeviceControlService`** (`apps/openfin_tv`, implements `PlayerDeviceControlService`):
  - `setWakelock(SetPlayerWakelockRequest request)` → `Future<ActionResult>` via `WakelockPlus.toggle(enable: request.isEnabled)`.
  - `isInPipModeStream` → `const Stream<bool>.empty()`.
  - `isPipSupported()` → `ObjectResult<bool>.success(data: false)`.
  - `getCurrentBrightness`, `setSessionBrightness`, `restoreSystemBrightness`, `getCurrentVolume`, `setDeviceVolume`, `configureAutoPictureInPicture` → clean no-op `ActionResult.success` / safe neutral `ObjectResult.success` (zero `screen_brightness` or mobile volume/PiP channels).
  - `enterPictureInPicture(EnterPlayerPipRequest request)` → `ActionResult.failure` with `OpenfinErrorCodes.playerDeviceControlUnsupported`.
- **`YoutubeIframePlayerEngine` / `HybridTrailerPlayerEngine` / `HybridTrailerPlayerEngineFactory`** (`openfin_player`):
  - Adds optional `String refererHeaderValue = YoutubeEmbedScriptBuilder.refererHeaderValue` (forwarded to `WebViewController.loadRequest(embedUri, headers: {'Referer': refererHeaderValue})`).
  - `YoutubeEmbedScriptBuilder.tvRefererHeaderValue = 'https://com.openfin.openfin_tv/'`.

---

## 3. Exact File & Class Inventory (1 Class Per File)

### 3.1 Workspace Tooling & Documentation
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | workspace root | `pubspec.yaml` | *(workspace manifest)* | Register `apps/openfin_tv` in Melos workspace |
| MODIFY | workspace tool | `tool/build_wireguard_native.ps1` | *(PowerShell script)* | Build `armeabi-v7a`, `arm64-v8a`, `x86_64` `.so` once & copy to `openfin_mobile` + `openfin_tv` (`-App all\|mobile\|tv`) |
| MODIFY | workspace tool | `tool/build_wireguard_native.sh` | *(POSIX shell script)* | Build `armeabi-v7a`, `arm64-v8a`, `x86_64` `.so` once & copy to `openfin_mobile` + `openfin_tv` (`all\|mobile\|tv`) |
| MODIFY | docs | `docs/BUILD.md` | *(build documentation)* | Add multi-ABI WireGuard & Android TV / Fire TV build + `adb` deployment guide |
| CREATE | docs/adr | `docs/adr/0016-android-tv-shell-dpad-focus-and-platform-scoped-feature-flags.md` | *(ADR-0016)* | Record TV shell, D-Pad focus, platform-scoped flags, and multi-ABI WireGuard architecture |

### 3.2 `packages/openfin_core`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/feature_flags/openfin_app_platform.dart` | `OpenfinAppPlatform` | Platform applicability enum (`mobile`, `tv`, `desktop`, `web`) + static scope sets |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_import_method.dart` | `WireguardImportMethod` | Capability enum (`configFile`, `pasteConfig`, `qrCode`, `manualEntry`) + Lot 2 `#62` seam |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `tvFeatureOverscanSafeArea` and `tvFeatureCollapsibleNavigationRail` constants |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_error_codes.dart` | `OpenfinErrorCodes` | Add `featureFlagUnsupportedOnPlatform` error code |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_error_localization_keys.dart` | `OpenfinErrorLocalizationKeys` | Add `featureFlagUnsupportedOnPlatform` l10n key |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/feature_flags/feature_flag_definition.dart` | `FeatureFlagDefinition` | Add `supportedPlatforms` set and `supportsPlatform(platform)` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/feature_flags/feature_flag_state.dart` | `FeatureFlagState` | Add `isSupportedOnActivePlatform` and gate `canToggle` |
| MODIFY | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/feature_flags/persistent_feature_flag_service.dart` | `PersistentFeatureFlagService` | Enforce `activePlatform` force-off, ignore stale out-of-platform overrides, reject unsupported writes |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/network/wireguard_profile_import_service.dart` | `WireguardProfileImportService` | Add `canPickConfigurationFile` and `supportedImportMethods` |
| MODIFY | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/network/unsupported_wireguard_profile_import_service.dart` | `UnsupportedWireguardProfileImportService` | Report `canPickConfigurationFile: false` and `{pasteConfig, manualEntry}` |
| MODIFY | `openfin_core/barrel` | `packages/openfin_core/lib/openfin_core.dart` | *(barrel)* | Export `OpenfinAppPlatform` and `WireguardImportMethod` |
| MODIFY | `openfin_core/docs` | `packages/openfin_core/README.md` | *(README)* | Document platform-scoped feature flags and `WireguardImportMethod` |

### 3.3 `packages/openfin_design_system`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_design_system/tokens` | `packages/openfin_design_system/lib/src/tokens/openfin_focus_tokens.dart` | `OpenfinFocusTokens` | Centralized D-Pad focus scales, glow alpha, and `ensureVisible` alignment constants |
| CREATE | `openfin_design_system/tokens` | `packages/openfin_design_system/lib/src/tokens/openfin_form_factor.dart` | `OpenfinFormFactor` | UI form-factor enum (`touch`, `tv`) |
| CREATE | `openfin_design_system/layout` | `packages/openfin_design_system/lib/src/layout/openfin_layout_scope.dart` | `OpenfinLayoutScope` | `InheritedWidget` publishing active `OpenfinFormFactor` and default media detail mode |
| CREATE | `openfin_design_system/components/focus` | `packages/openfin_design_system/lib/src/components/focus/glass_focus_frame_widget.dart` | `GlassFocusFrameWidget` | Reusable zero-blur D-Pad focus indicator (`colorScheme.primary` luminous ring, Reduced Motion-aware scale lift, smooth `ensureVisible`) |
| CREATE | `openfin_design_system/layout` | `packages/openfin_design_system/lib/src/layout/glass_tv_overscan_frame_widget.dart` | `GlassTvOverscanFrameWidget` | Animated `48dp × 27dp` TV overscan safe-area wrapper respecting Reduced Motion |
| CREATE | `openfin_design_system/layout` | `packages/openfin_design_system/lib/src/layout/glass_navigation_rail_widget.dart` | `GlassNavigationRailWidget` | Collapsible/persistent Left Glass Navigation Rail (`Layer 2` blur budget) driven dynamically from `GlassDockDestination` |
| CREATE | `openfin_design_system/layout` | `packages/openfin_design_system/lib/src/layout/glass_navigation_rail_item_widget.dart` | `GlassNavigationRailItemWidget` | Individual focusable destination item inside `GlassNavigationRailWidget` |
| MODIFY | `openfin_design_system/tokens` | `packages/openfin_design_system/lib/src/tokens/openfin_spacing.dart` | `OpenfinSpacing` | Add TV overscan (`48dp`/`27dp`), rail widths (`76dp`/`228dp`), and focus ring geometry tokens |
| MODIFY | `openfin_design_system/tokens` | `packages/openfin_design_system/lib/src/tokens/openfin_motion.dart` | `OpenfinMotion` | Add `focusTransition` and `navigationRailTransition` durations |
| MODIFY | `openfin_design_system/theme` | `packages/openfin_design_system/lib/src/theme/openfin_theme_context_extension.dart` | `OpenfinThemeContextExtension` | Expose `openfinFormFactor`, `isTvFormFactor`, and `openfinDefaultMediaDetailMode` |
| MODIFY | `openfin_design_system/layout` | `packages/openfin_design_system/lib/src/layout/adaptive_detail_presentation_mode.dart` | `AdaptiveDetailPresentationMode` | Add `fullscreen` mode for 10-foot TV Media Detail |
| MODIFY | `openfin_design_system/layout` | `packages/openfin_design_system/lib/src/layout/adaptive_expandable_detail_scaffold.dart` | `AdaptiveExpandableDetailScaffold` | Support `AdaptiveDetailPresentationMode.fullscreen`, `Offstage` master preservation, `FocusScope` entry, and deterministic focus restoration on close |
| MODIFY | `openfin_design_system/layout` | `packages/openfin_design_system/lib/src/layout/adaptive_master_detail_scaffold.dart` | `AdaptiveMasterDetailScaffold` | Wrap Master and Detail panes in explicit `FocusTraversalGroup`s and upgrade compact Back button with `GlassFocusFrameWidget` |
| MODIFY | `openfin_design_system/layout` | `packages/openfin_design_system/lib/src/layout/glass_detail_pane_header_widget.dart` | `GlassDetailPaneHeaderWidget` | Wrap Detail Close button in `GlassFocusFrameWidget` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_browse_top_control_bar_widget.dart` | `GlassBrowseTopControlBarWidget` | Add optional D-Pad Refresh button (`isRefreshVisible`, `isRefreshing`, `refreshTooltip`, `onRefresh`, `refreshButtonKey`) + `BACK` handling to collapse expanded search & restore focus |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_action_button_widget.dart` | `GlassActionButtonWidget` | Integrate `GlassFocusFrameWidget` + optional `focusNode` / `autofocus` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_icon_action_button_widget.dart` | `GlassIconActionButtonWidget` | Integrate `GlassFocusFrameWidget` (circular ring) + optional `focusNode` / `autofocus` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_icon_badge_button_widget.dart` | `GlassIconBadgeButtonWidget` | Integrate `GlassFocusFrameWidget` + optional `focusNode` / `autofocus` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_chip_widget.dart` | `GlassChipWidget` | Integrate `GlassFocusFrameWidget` + optional `focusNode` / `autofocus` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_segmented_item_widget.dart` | `GlassSegmentedItemWidget` | Integrate `GlassFocusFrameWidget` on each segment |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_switch_tile_widget.dart` | `GlassSwitchTileWidget` | Integrate `GlassFocusFrameWidget` + `ExcludeFocus` on inner `Switch` for single-stop D-Pad toggle |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_action_tile_widget.dart` | `GlassActionTileWidget` | Integrate `GlassFocusFrameWidget` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_selectable_list_tile_widget.dart` | `GlassSelectableListTileWidget` | Integrate `GlassFocusFrameWidget` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_navigation_pill_tile_widget.dart` | `GlassNavigationPillTileWidget` | Integrate `GlassFocusFrameWidget` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_popover_menu_tile_widget.dart` | `GlassPopoverMenuTileWidget` | Integrate `GlassFocusFrameWidget` + optional `autofocus` |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_popover_menu_surface_widget.dart` | `GlassPopoverMenuSurfaceWidget` | Wrap items in `FocusScope(autofocus: true)` for D-Pad popover navigation |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_search_field_widget.dart` | `GlassSearchFieldWidget` | Use `OpenfinSpacing.focusRingWidth` focus border on TV & clean D-Pad focus behavior |
| MODIFY | `openfin_design_system/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_text_field_widget.dart` | `GlassTextFieldWidget` | Use `OpenfinSpacing.focusRingWidth` focus border on TV & ensure visibility on focus |
| MODIFY | `openfin_design_system/feedback` | `packages/openfin_design_system/lib/src/components/feedback/glass_confirmation_dialog_widget.dart` | `GlassConfirmationDialogWidget` | Add `autofocusCancel` (default `true`) + `FocusTraversalGroup` so Cancel is focused by default on TV Exit dialog |
| MODIFY | `openfin_design_system/media` | `packages/openfin_design_system/lib/src/components/media/full_bleed_media_poster_card_widget.dart` | `FullBleedMediaPosterCardWidget` | Integrate `GlassFocusFrameWidget` (`enableScale: true`, `focusScale: OpenfinFocusTokens.defaultFocusScale`) |
| MODIFY | `openfin_design_system/media` | `packages/openfin_design_system/lib/src/components/media/media_poster_card_widget.dart` | `MediaPosterCardWidget` | Integrate `GlassFocusFrameWidget` (`enableScale: true`) |
| MODIFY | `openfin_design_system/media` | `packages/openfin_design_system/lib/src/components/media/media_spotlight_backdrop_card_widget.dart` | `MediaSpotlightBackdropCardWidget` | Integrate `GlassFocusFrameWidget` + `onFocusChange` callback |
| MODIFY | `openfin_design_system/media` | `packages/openfin_design_system/lib/src/components/media/spotlight_backdrop_carousel_widget.dart` | `SpotlightBackdropCarouselWidget` | Sync `PageController` & `_activePageIndex` when a card receives D-Pad focus |
| MODIFY | `openfin_design_system/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_season_pill_rail_widget.dart` | `MediaDetailSeasonPillRailWidget` | Integrate `GlassFocusFrameWidget` on season pills |
| MODIFY | `openfin_design_system/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_episode_thumbnail_widget.dart` | `MediaDetailEpisodeThumbnailWidget` | Integrate `GlassFocusFrameWidget` on playable episode thumbnail |
| MODIFY | `openfin_design_system/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_version_selector_widget.dart` | `MediaDetailVersionSelectorWidget` | Integrate `GlassFocusFrameWidget` on version selector pill |
| MODIFY | `openfin_design_system/barrel` | `packages/openfin_design_system/lib/openfin_design_system.dart` | *(barrel)* | Export all 7 new symbols |
| MODIFY | `openfin_design_system/docs` | `packages/openfin_design_system/README.md` | *(README)* | Document 10-foot D-Pad focus system, Navigation Rail, Overscan frame, and fullscreen detail mode |

### 3.4 `packages/openfin_player`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_player/data` | `packages/openfin_player/lib/src/data/youtube_embed_script_builder.dart` | `YoutubeEmbedScriptBuilder` | Add `tvRefererHeaderValue = 'https://com.openfin.openfin_tv/'` alongside `refererHeaderValue` |
| MODIFY | `openfin_player/data` | `packages/openfin_player/lib/src/data/youtube_iframe_player_engine.dart` | `YoutubeIframePlayerEngine` | Accept configurable `refererHeaderValue` (defaulting to `YoutubeEmbedScriptBuilder.refererHeaderValue`) |
| MODIFY | `openfin_player/data` | `packages/openfin_player/lib/src/data/hybrid_trailer_player_engine.dart` | `HybridTrailerPlayerEngine` | Forward `youtubeRefererHeaderValue` to created `YoutubeIframePlayerEngine` |
| MODIFY | `openfin_player/data` | `packages/openfin_player/lib/src/data/hybrid_trailer_player_engine_factory.dart` | `HybridTrailerPlayerEngineFactory` | Forward `youtubeRefererHeaderValue` to created `HybridTrailerPlayerEngine` |
| MODIFY | `openfin_player/docs` | `packages/openfin_player/README.md` | *(README)* | Document configurable YouTube embed `Referer` for TV & mobile |

### 3.5 Feature Packages (`feature_player`, `feature_catalogue`, `feature_library`, `feature_settings`)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `feature_player/module` | `packages/features/feature_player/lib/src/module/player_module_manifest.dart` | `PlayerModuleManifest` | Mark `player.feature.cast` & `player.feature.cast_vpn_relay` as `OpenfinAppPlatform.mobileOnly` |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/pages/catalogue_module_page.dart` | `CatalogueModulePage` | Use `AdaptiveDetailPresentationMode.fullscreen` when `context.isTvFormFactor`; wire D-Pad Refresh across `Movies`, `Series`, and `For You` rails |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/controls/catalogue_top_control_bar_widget.dart` | `CatalogueTopControlBarWidget` | Show focusable Refresh button when `context.isTvFormFactor` (with localized tooltip & loading state) |
| MODIFY | `feature_catalogue/l10n` | `packages/features/feature_catalogue/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureCatalogueLocalizations` | Add `catalogueRefreshTooltip` in EN + FR |
| MODIFY | `feature_catalogue/docs` | `packages/features/feature_catalogue/README.md` | *(README)* | Document TV fullscreen detail & D-Pad refresh action |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/pages/library_module_page.dart` | `LibraryModulePage` | Use `AdaptiveDetailPresentationMode.fullscreen` when `context.isTvFormFactor`; wire D-Pad Refresh action |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/widgets/controls/library_top_control_bar_widget.dart` | `LibraryTopControlBarWidget` | Show focusable Refresh button when `context.isTvFormFactor` (with localized tooltip & loading state) |
| MODIFY | `feature_library/l10n` | `packages/features/feature_library/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureLibraryLocalizations` | Add `libraryRefreshTooltip` in EN + FR |
| MODIFY | `feature_library/docs` | `packages/features/feature_library/README.md` | *(README)* | Document TV fullscreen detail & D-Pad refresh action |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/feature_flags/openfin_app_platform_provider.dart` | `openfinAppPlatformProvider` | Riverpod provider exposing active `OpenfinAppPlatform` (defaults to `mobile`; overridden to `tv` by `apps/openfin_tv`) |
| MODIFY | `feature_settings/module` | `packages/features/feature_settings/lib/src/module/settings_module_manifest.dart` | `SettingsModuleManifest` | Register `tv.feature.overscan_safe_area` & `tv.feature.collapsible_navigation_rail` (`supportedPlatforms: OpenfinAppPlatform.tvOnly`, `defaultEnabled: true`) |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/feature_flags/feature_flag_service_provider.dart` | `featureFlagServiceProvider` | Pass `activePlatform: ref.watch(openfinAppPlatformProvider)` to `PersistentFeatureFlagService` |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/feature_flags/feature_flags_notifier.dart` | `FeatureFlagsNotifier` | Evaluate initial default states against `openfinAppPlatformProvider` |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/state/feature_flags_view_state.dart` | `FeatureFlagsViewState` | Add `visibleFlags` getter and restrict `areAllDefaults` to `visibleFlags` only |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/modules/settings_modules_flags_tab_widget.dart` | `SettingsModulesFlagsTabWidget` | Iterate `flagsState.visibleFlags` |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/modules/settings_sections_flags_tab_widget.dart` | `SettingsSectionsFlagsTabWidget` | Iterate `flagsState.visibleFlags` |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/modules/feature_flag_tile_widget.dart` | `FeatureFlagTileWidget` | Wrap in `GlassFocusFrameWidget` + `InkWell` with `ExcludeFocus` around `Switch` for single-stop D-Pad toggling |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/appearance/settings_appearance_accessibility_tab_widget.dart` | `SettingsAppearanceAccessibilityTabWidget` | Render TV-only **TV Overscan Safe Area** `GlassSwitchTileWidget` bound live to `tv.feature.overscan_safe_area` |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/network_transport_integration_section_widget.dart` | `NetworkTransportIntegrationSectionWidget` | Pass `supportedImportMethods`, `canScanQrCode`, and `isTvPlatform` from `WireguardProfileImportService` & `openfinAppPlatformProvider` |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/wireguard_setup_methods_grid_widget.dart` | `WireguardSetupMethodsGridWidget` | Render only supported methods (hiding File Import & QR Scan completely on TV, preserving all 4 on mobile) + optional `additionalMethodTiles` list for Lot 2 `#62` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Resolve titles & descriptions for `tv.feature.overscan_safe_area` and `tv.feature.collapsible_navigation_rail` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/settings_error_message_resolver.dart` | `SettingsErrorMessageResolver` | Resolve `errorFeatureFlagUnsupportedOnPlatform` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureSettingsLocalizations` | Add TV Overscan, TV Rail flag, TV WireGuard manual-only guidance, and unsupported-platform error strings (EN + FR) |
| MODIFY | `feature_settings/barrel` | `packages/features/feature_settings/lib/feature_settings.dart` | *(barrel)* | Export `openfinAppPlatformProvider` |
| MODIFY | `feature_settings/docs` | `packages/features/feature_settings/README.md` | *(README)* | Document platform-scoped flag filtering, TV Overscan accessibility toggle, and WireGuard capability seam |

### 3.6 `apps/openfin_mobile` (Parity & Zero-Regression Wiring)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Pass `activePlatform: OpenfinAppPlatform.mobile` to `PersistentFeatureFlagService` and override `openfinAppPlatformProvider` |
| MODIFY | `openfin_mobile/data` | `apps/openfin_mobile/lib/src/data/mobile_wireguard_profile_import_service.dart` | `MobileWireguardProfileImportService` | Implement `canPickConfigurationFile => true` and `supportedImportMethods` |
| MODIFY | `openfin_mobile/l10n` | `apps/openfin_mobile/lib/src/l10n/openfin_error_message_resolver.dart` | `OpenfinErrorMessageResolver` | Resolve `errorFeatureFlagUnsupportedOnPlatform` |
| MODIFY | `openfin_mobile/l10n` | `apps/openfin_mobile/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `OpenfinMobileLocalizations` | Add `errorFeatureFlagUnsupportedOnPlatform` in EN + FR |

### 3.7 `apps/openfin_tv` (New 10-Foot Composition Shell)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_tv/config` | `apps/openfin_tv/pubspec.yaml` | *(manifest)* | TV app manifest (zero `mobile_scanner`, `screen_brightness`, `file_picker`) |
| CREATE | `openfin_tv/config` | `apps/openfin_tv/l10n.yaml` | *(l10n config)* | Generates `OpenfinTvLocalizations` from `lib/src/l10n/app_en.arb` + `app_fr.arb` |
| CREATE | `openfin_tv/config` | `apps/openfin_tv/analysis_options.yaml` | *(analyzer config)* | Includes workspace strict analyzer rules |
| CREATE | `openfin_tv/docs` | `apps/openfin_tv/README.md` | *(README)* | Documents TV composition root, dependencies, D-Pad navigation, and build steps |
| CREATE | `openfin_tv/assets` | `apps/openfin_tv/assets/icons/openfin_icon_tv.png` | *(asset)* | Copied from `assets/branding/openfin_icon_tv.png` |
| CREATE | `openfin_tv/entry` | `apps/openfin_tv/lib/main.dart` | `main` | Thin entrypoint initializing storage, loopback overrides, image cache, and `OpenfinTvBootstrap` |
| CREATE | `openfin_tv/app` | `apps/openfin_tv/lib/src/app/tv_image_cache_configurator.dart` | `TvImageCacheConfigurator` | Configures bounded `ImageCache` limits appropriate for TV/Fire Stick RAM |
| CREATE | `openfin_tv/app` | `apps/openfin_tv/lib/src/app/openfin_tv_bootstrap.dart` | `OpenfinTvBootstrap` | Pre-first-frame hydration & Riverpod composition root (`OpenfinAppPlatform.tv`, unsupported Cast/File/QR, wakelock-only device control, TV YouTube `Referer`) |
| CREATE | `openfin_tv/app` | `apps/openfin_tv/lib/src/app/openfin_tv_app.dart` | `OpenfinTvApp` | Root `MaterialApp.router` wrapped in `OpenfinLayoutScope(formFactor: OpenfinFormFactor.tv)` with live theme/locale switching & WireGuard resume hook |
| CREATE | `openfin_tv/data` | `apps/openfin_tv/lib/src/data/tv_shared_preferences_key_value_store.dart` | `TvSharedPreferencesKeyValueStore` | `LocalKeyValueStore` adapter backed by `SharedPreferences` |
| CREATE | `openfin_tv/data` | `apps/openfin_tv/lib/src/data/tv_flutter_secure_storage_key_value_store.dart` | `TvFlutterSecureStorageKeyValueStore` | `SecureKeyValueStore` adapter backed by Android Keystore (`flutter_secure_storage`) |
| CREATE | `openfin_tv/data` | `apps/openfin_tv/lib/src/data/tv_loopback_bypass_http_overrides.dart` | `TvLoopbackBypassHttpOverrides` | `HttpOverrides` forcing `DIRECT` for `127.0.0.1` ADR-0013 WireGuard loopback bridge |
| CREATE | `openfin_tv/data` | `apps/openfin_tv/lib/src/data/tv_method_channel_network_connectivity_observer.dart` | `TvMethodChannelNetworkConnectivityObserver` | `NetworkConnectivityObserver` on `com.openfin.openfin_tv/network_events` |
| CREATE | `openfin_tv/data` | `apps/openfin_tv/lib/src/data/tv_player_device_control_service.dart` | `TvPlayerDeviceControlService` | Wakelock-only `PlayerDeviceControlService` (no brightness, PiP, or touch-volume) |
| CREATE | `openfin_tv/data` | `apps/openfin_tv/lib/src/data/tv_url_launcher_external_url_service.dart` | `TvUrlLauncherExternalUrlService` | `ExternalUrlLauncherService` adapter via `url_launcher` |
| CREATE | `openfin_tv/module` | `apps/openfin_tv/lib/src/module/tv_module_catalog.dart` | `TvModuleCatalog` | Builds `ModuleRegistry` (`Catalogue`, `Library`, `Player`, `Settings`) |
| CREATE | `openfin_tv/module` | `apps/openfin_tv/lib/src/module/tv_module_registry_provider.dart` | `tvModuleRegistryProvider` | Riverpod provider exposing TV `ModuleRegistry` |
| CREATE | `openfin_tv/module` | `apps/openfin_tv/lib/src/module/tv_navigation_destination_resolver.dart` | `TvNavigationDestinationResolver` | Maps active `OpenfinModuleDescriptor`s to localized `GlassDockDestination` entries for the Rail |
| CREATE | `openfin_tv/navigation` | `apps/openfin_tv/lib/src/navigation/tv_root_navigator_key_provider.dart` | `tvRootNavigatorKeyProvider` | Root `GlobalKey<NavigatorState>` provider |
| CREATE | `openfin_tv/navigation` | `apps/openfin_tv/lib/src/navigation/tv_router_refresh_listenable.dart` | `TvRouterRefreshListenable` | `ChangeNotifier` triggering GoRouter redirects on live flag toggles |
| CREATE | `openfin_tv/navigation` | `apps/openfin_tv/lib/src/navigation/openfin_tv_router_provider.dart` | `openfinTvRouterProvider` | Reactive `GoRouter` mounting `OpenfinTvModularShellPage`, `/catalogue`, `/library`, `/settings`, `/player`, `/trailer` wrapped in `ModuleErrorBoundaryWidget` |
| CREATE | `openfin_tv/presentation` | `apps/openfin_tv/lib/src/presentation/providers/tv_ambient_trailer_focus_coordinator_provider.dart` | `tvAmbientTrailerFocusCoordinatorProvider` | Scoped `AmbientTrailerFocusCoordinator` provider for TV |
| CREATE | `openfin_tv/presentation` | `apps/openfin_tv/lib/src/presentation/pages/openfin_tv_modular_shell_page.dart` | `OpenfinTvModularShellPage` | 10-foot shell composing `GlassAmbientBackdropWidget`, `GlassTvOverscanFrameWidget`, `GlassNavigationRailWidget`, `TvShellErrorBannerWidget`, directional Rail ↔ Content focus coordination, and layered `BACK` → Exit confirmation dialog |
| CREATE | `openfin_tv/presentation` | `apps/openfin_tv/lib/src/presentation/widgets/tv_shell_error_banner_widget.dart` | `TvShellErrorBannerWidget` | Non-blocking localized Glass error banner for TV shell hydration/flag errors |
| CREATE | `openfin_tv/theme` | `apps/openfin_tv/lib/src/theme/openfin_tv_theme_mapper.dart` | `OpenfinTvThemeMapper` | Maps `OpenfinThemePreferences` to Light/Dark `ThemeData` via `OpenfinThemeBuilder` |
| CREATE | `openfin_tv/l10n` | `apps/openfin_tv/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `OpenfinTvLocalizations` | Complete EN + FR TV shell, Navigation Rail, Exit confirmation dialog, and error strings |
| CREATE | `openfin_tv/l10n` | `apps/openfin_tv/lib/src/l10n/tv_error_message_resolver.dart` | `TvErrorMessageResolver` | Resolves `OpenfinError` keys to localized TV strings |
| CREATE | `openfin_tv/android` | `apps/openfin_tv/android/build.gradle.kts`, `settings.gradle.kts`, `gradle.properties`, `gradle/wrapper/gradle-wrapper.properties`, `app/build.gradle.kts` | *(Gradle build)* | `applicationId = "com.openfin.openfin_tv"`, `minSdk = 28`, zero GMS/Cast/MediaRouter |
| CREATE | `openfin_tv/android` | `apps/openfin_tv/android/app/src/main/AndroidManifest.xml`, `src/debug/AndroidManifest.xml`, `src/profile/AndroidManifest.xml` | *(Android Manifest)* | `LEANBACK_LAUNCHER`, `android.software.leanback` (`required="true"`), `android.hardware.touchscreen` (`required="false"`), `android:banner="@drawable/tv_banner"`, zero `CAMERA` permission, `usesCleartextTraffic="false"` |
| CREATE | `openfin_tv/android` | `apps/openfin_tv/android/app/src/main/kotlin/com/openfin/openfin_tv/MainActivity.kt` | `MainActivity` | Minimal `FlutterActivity` wiring `OpenfinNetworkMonitorBridge` only |
| CREATE | `openfin_tv/android` | `apps/openfin_tv/android/app/src/main/kotlin/com/openfin/openfin_tv/OpenfinNetworkMonitorBridge.kt` | `OpenfinNetworkMonitorBridge` | Android `ConnectivityManager` default-network callback bridging `com.openfin.openfin_tv/network_events` for WireGuard UDP rebind |
| CREATE | `openfin_tv/android` | `apps/openfin_tv/android/app/src/main/res/**` (`mipmap-*`, `drawable-xhdpi/tv_banner.png`, `drawable-xxhdpi/tv_banner.png`, `drawable-*/ic_launcher_foreground.png`, `mipmap-anydpi-v26/ic_launcher.xml`, `xml/network_security_config.xml`, `values/colors.xml`, `values/strings.xml`, `values-fr/strings.xml`, `values/styles.xml`, `values-night/styles.xml`, `drawable*/launch_background.xml`) | *(Android TV resources)* | Launcher icons + `320×180dp` TV banner generated from `assets/branding/openfin_icon_tv.png`, strict HTTPS + `127.0.0.1` loopback network security config |

---

## 4. Plugins, Feature Flags & UI Slots

### 4.1 Registered & Reclassified Feature Flags
| Flag ID | Scope | Supported Platforms | Default | Lifecycle | Live Toggle Behavior |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `tv.feature.overscan_safe_area` *(NEW)* | `capability` | `OpenfinAppPlatform.tvOnly` | `true` | `permanent` | Immediately animates `GlassTvOverscanFrameWidget` padding between `48dp × 27dp` and `0dp` on TV; persisted across restarts; mirrored in **Settings → Appearance → Accessibility** and **Settings → Modules & Feature Flags → Sections**. Hidden & forced `false` on mobile. |
| `tv.feature.collapsible_navigation_rail` *(NEW)* | `capability` | `OpenfinAppPlatform.tvOnly` | `true` | `permanent` | **ON:** `GlassNavigationRailWidget` collapses to `76dp` icons when browsing content and expands to `228dp` with labels when focused. **OFF:** Rail stays persistently expanded at `228dp`. Hidden & forced `false` on mobile. |
| `player.feature.cast` *(RECLASSIFIED)* | `capability` | `OpenfinAppPlatform.mobileOnly` | `true` | `permanent` | Unchanged on mobile (`dependsOnFlags: [capability.player.enabled]`). Completely hidden in Settings & forced `false` on TV. |
| `player.feature.cast_vpn_relay` *(RECLASSIFIED)* | `capability` | `OpenfinAppPlatform.mobileOnly` | `true` | `permanent` | Unchanged on mobile (`dependsOnFlags: [player.feature.cast, capability.vpn.wireguard.enabled]`). Completely hidden in Settings & forced `false` on TV. |
| All 27 other existing flags | *(unchanged)* | `OpenfinAppPlatform.all` | *(unchanged)* | *(unchanged)* | Visible and live-toggleable on both `openfin_mobile` and `openfin_tv`. |

### 4.2 UI Slots & Error Boundaries
- **Level-1 Modules in `TvModuleCatalog`:** `ModuleIds.catalogue`, `ModuleIds.library`, `ModuleIds.player`, `ModuleIds.settings` — every routed destination wrapped in `ModuleErrorBoundaryWidget` with D-Pad-focusable Retry action.
- **UI Slots Preserved:** `UiSlotIds.catalogueForYouSections`, `UiSlotIds.catalogueDetail`, `UiSlotIds.libraryDetail`, `UiSlotIds.mediaDetailActions`, `UiSlotIds.settingsAppearance` (hosts TV Overscan toggle on TV), `UiSlotIds.settingsModules`, `UiSlotIds.settingsIntegrations` (Network & VPN with TV-filtered setup methods), `UiSlotIds.settingsComponents`, `UiSlotIds.settingsDiagnostics`.
- **Hot-Toggle & Focus Safety:** Disabling `module.catalogue` or `module.library` live immediately removes its item from `GlassNavigationRailWidget`, redirects via `openfinTvRouterProvider` if active, clamps `selectedIndex`, and preserves valid focus (falling back to `Settings` when all optional modules are disabled).
- **Offline / Unconfigured Handling:** All recovery cards (`CatalogueConnectionRecoveryWidget`, `LibraryConnectionRecoveryWidget`, feed state panels, and `ModuleErrorBoundaryWidget`) use upgraded `GlassActionButtonWidget` controls so every recovery CTA is immediately D-Pad reachable.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

### 5.1 Design System Primitives Reused
- `GlassAmbientBackdropWidget`, `GlassSurfaceWidget`, `GlassCardWidget`, `GlassSectionHeaderWidget`, `GlassDockDestination`, `GlassDockInsetScope` (published with `bottomInset: 0.0` on TV since no bottom dock occupies bottom viewport space), `AdaptiveMasterDetailScaffold`, `AdaptiveExpandableDetailScaffold`, `GlassConfirmationDialogWidget`, `GlassBrowseTopControlBarWidget`, `ModuleErrorBoundaryWidget`.

### 5.2 New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation)
All 5 new visual primitives are domain-agnostic and cross-feature, placed in `packages/openfin_design_system` (zero `Widget _build...()` helper methods):
1. **`GlassFocusFrameWidget`** (`components/focus/glass_focus_frame_widget.dart`) — Single source of truth for D-Pad focus visuals across all buttons, tiles, chips, cards, pills, and rail items (`2.5dp` `colorScheme.primary` luminous rim, `14dp` soft accent glow suppressed in Reduced Transparency, `1.02`–`1.04` focus scale suppressed in Reduced Motion, and automatic `Scrollable.ensureVisible` on D-Pad focus).
2. **`GlassNavigationRailWidget`** (`layout/glass_navigation_rail_widget.dart`) — 10-foot collapsible/persistent Left Glass Navigation Rail (`Layer 2`).
3. **`GlassNavigationRailItemWidget`** (`layout/glass_navigation_rail_item_widget.dart`) — Focusable destination row inside `GlassNavigationRailWidget`.
4. **`GlassTvOverscanFrameWidget`** (`layout/glass_tv_overscan_frame_widget.dart`) — Animated `48dp × 27dp` TV overscan safe-area container.
5. **`OpenfinLayoutScope`** (`layout/openfin_layout_scope.dart`) — Inherited form-factor scope keeping `openfin_design_system` decoupled from `openfin_core`.

### 5.3 GPU Blur Budget & Layered `BACK` Verification
- **GPU Blur Budget (`<= 2` simultaneous `BackdropFilter` layers everywhere on TV):**
  - `Layer 0`: `GlassAmbientBackdropWidget` (0 blur).
  - `Layer 1`: Active page's `GlassSurfaceWidget(level: GlassSurfaceLevel.regular)` (Master grid/hub, Settings split panes, or Fullscreen Media Detail while Master is `Offstage` = 0 blur).
  - `Layer 2`: `GlassNavigationRailWidget` (`GlassSurfaceLevel.dock`, 1 blur layer).
  - All scrolling cards, buttons, tiles, and `GlassFocusFrameWidget` overlays use **0 `BackdropFilter`** layers.
  - Under **Reduced Transparency**, all blur collapses to `0` and focus rings render as crisp opaque high-contrast `colorScheme.primary` borders.
  - Under **Reduced Motion**, focus scale elevation is suppressed (`scale == 1.0`), and rail/overscan/detail transitions use `OpenfinMotion.instant`.
- **Layered `BACK` Handling Order (Deterministic & Race-Free):**
  1. Soft Keyboard (IME) → dismissed natively by OS before Flutter receives `BACK`.
  2. Active Modal Dialog / Anchored Popover / Fullscreen `/player` or `/trailer` route / Expanded Search bar → closed via route `Navigator` or inner `PopScope`, restoring focus to its trigger.
  3. Fullscreen Media Detail (`AdaptiveExpandableDetailScaffold`) → closed via `PopScope(canPop: !hasDetail)`, restoring focus to captured `_previousMasterFocusNode` (with fallback to master `FocusScopeNode` if item disappeared after refresh).
  4. Page Content (`!_railFocusScopeNode.hasFocus`) → `OpenfinTvModularShellPage` intercepts `PopScope(canPop: false)` and transfers focus to the active destination in `GlassNavigationRailWidget` (expanding the rail if collapsible).
  5. Already in Navigation Rail (`_railFocusScopeNode.hasFocus`) → opens `GlassConfirmationDialogWidget` (**Exit Openfin?** with Cancel auto-focused), guarded by `_isExitDialogOpen` so rapid `BACK` presses never stack dialogs or exit silently.

### 5.4 New Localization Keys (EN + FR Mandatory)
| Package | ARB Key | English (`en`) | French (`fr`) |
| :--- | :--- | :--- | :--- |
| `feature_catalogue` | `catalogueRefreshTooltip` | `Refresh catalogue` | `Actualiser le catalogue` |
| `feature_library` | `libraryRefreshTooltip` | `Refresh library` | `Actualiser la bibliothèque` |
| `feature_settings` | `flagTvOverscanSafeAreaTitle` | `TV Overscan Safe Area` | `Zone de sécurité TV (Overscan)` |
| `feature_settings` | `flagTvOverscanSafeAreaDescription` | `Adds a 5% safe margin (48dp × 27dp) around the TV interface to prevent edge clipping on television displays.` | `Ajoute une marge de sécurité de 5 % (48dp × 27dp) autour de l'interface TV pour éviter le rognage sur les téléviseurs.` |
| `feature_settings` | `flagTvCollapsibleNavigationRailTitle` | `Collapsible TV Navigation Rail` | `Barre de navigation TV rétractable` |
| `feature_settings` | `flagTvCollapsibleNavigationRailDescription` | `Automatically collapses the left navigation rail to compact icons while browsing content and expands it with labels when focused.` | `Réduit automatiquement la barre de navigation gauche en icônes compactes pendant la navigation et l'affiche avec ses libellés au focus.` |
| `feature_settings` | `tvOverscanSectionTitle` | `TV Display Safe Area` | `Zone d'affichage TV` |
| `feature_settings` | `tvOverscanSwitchTitle` | `TV Overscan Safe Area` | `Zone de sécurité TV (Overscan)` |
| `feature_settings` | `tvOverscanSwitchSubtitle` | `Keep a 5% margin (48dp × 27dp) around the screen. Turn off for zero-overscan TVs and emulators.` | `Conserve une marge de 5 % (48dp × 27dp) autour de l'écran. Désactivez cette option pour les écrans et émulateurs sans overscan.` |
| `feature_settings` | `wireguardSetupSubtitleManualOnly` | `Paste a WireGuard .conf configuration or enter your tunnel settings manually.` | `Collez une configuration WireGuard .conf ou saisissez les paramètres du tunnel manuellement.` |
| `feature_settings` | `errorFeatureFlagUnsupportedOnPlatform` | `This feature flag is not available on this platform.` | `Ce drapeau de fonctionnalité n'est pas disponible sur cette plateforme.` |
| `apps/openfin_mobile` | `errorFeatureFlagUnsupportedOnPlatform` | `This feature flag is not available on this platform.` | `Ce drapeau de fonctionnalité n'est pas disponible sur cette plateforme.` |
| `apps/openfin_tv` | `appTitle` | `Openfin` | `Openfin` |
| `apps/openfin_tv` | `navigationRailSemanticsLabel` | `Primary navigation rail` | `Barre de navigation principale` |
| `apps/openfin_tv` | `dockDestinationCatalogue` / `Library` / `Settings` | `Catalogue` / `Library` / `Settings` | `Catalogue` / `Bibliothèque` / `Paramètres` |
| `apps/openfin_tv` | `exitAppDialogTitle` | `Exit Openfin?` | `Quitter Openfin ?` |
| `apps/openfin_tv` | `exitAppDialogMessage` | `Are you sure you want to close Openfin and return to the TV home screen?` | `Voulez-vous vraiment fermer Openfin et revenir à l'écran d'accueil de la TV ?` |
| `apps/openfin_tv` | `exitAppDialogCancelAction` | `Cancel` | `Annuler` |
| `apps/openfin_tv` | `exitAppDialogConfirmAction` | `Exit` | `Quitter` |
| `apps/openfin_tv` | *(shared shell, module error boundary, and Openfin error keys mirroring `openfin_mobile`)* | *(complete EN)* | *(complete FR)* |

---

## 6. Documentation Plan

### 6.1 Package READMEs to Create / Update
- **Create:** `apps/openfin_tv/README.md`
- **Update:** `packages/openfin_core/README.md`, `packages/openfin_design_system/README.md`, `packages/openfin_player/README.md`, `packages/features/feature_catalogue/README.md`, `packages/features/feature_library/README.md`, `packages/features/feature_settings/README.md`, `docs/BUILD.md`
- **Create ADR:** `docs/adr/0016-android-tv-shell-dpad-focus-and-platform-scoped-feature-flags.md`

### 6.2 Complex Logic Requiring Detailed Inline Comments
1. **`PersistentFeatureFlagService._resolveFlagStates` & `_loadOverrides`** (`openfin_core`): WHY out-of-platform persisted overrides are ignored without flagging corruption, why `effectiveEnabled` is forced `false` regardless of storage or parent dependencies, and how `areAllDefaults` excludes out-of-platform flags.
2. **`GlassFocusFrameWidget`** (`openfin_design_system`): WHY `Scrollable.ensureVisible` is guarded by traditional/TV highlight mode (avoiding mobile touch jump regressions) and WHY Reduced Motion suppresses scale while keeping the focus ring intact.
3. **`AdaptiveExpandableDetailScaffold`** (`openfin_design_system`): WHY `AdaptiveDetailPresentationMode.fullscreen` retains Master in `Offstage` + `TickerMode(enabled: false)` (0 `BackdropFilter` layers + scroll offset preserved) and the post-frame focus restoration algorithm with fallback when the originating card is no longer mounted.
4. **`OpenfinTvModularShellPage`** (`apps/openfin_tv`): Step-by-step layered `BACK` state machine (IME/dialog/search → detail → rail → exit confirmation) and rapid-`BACK` re-entrancy guard (`_isExitDialogOpen`), plus `LEFT` edge-escape traversal from content into the Navigation Rail.
5. **`tool/build_wireguard_native.{ps1,sh}`**: WHY `armeabi-v7a` uses `GOARCH=arm GOARM=7 CC=armv7a-linux-androideabi24-clang` (Fire TV 32-bit sticks) and why each ABI is compiled once then copied to both `openfin_mobile` and `openfin_tv`.

---

## 7. Targeted Test Plan

All test files mirror `lib/src/...` paths under `test/`, use `<TestedClassName>Test` root group names, `<methodUnderTest>_[<testedCase>_]<expectedResult>` test names, and mandatory `// Context:` + `// Expected result:` comments above every test.

### 7.1 Unit Tests
1. **`packages/openfin_core/test/data/services/feature_flags/persistent_feature_flag_service_test.dart`** *(extend)*:
   - `getFeatureFlags_tvPlatform_forcesMobileOnlyFlagsDisabledAndUnsupported`
   - `getFeatureFlags_mobilePlatform_forcesTvOnlyFlagsDisabledAndUnsupported`
   - `getFeatureFlags_staleOutOfPlatformOverrideInStorage_ignoresWithoutCorruptionError`
   - `setFeatureFlag_unsupportedOnActivePlatform_returnsValidationErrorWithoutMutatingStorage`
2. **`packages/openfin_core/test/data/services/network/unsupported_wireguard_profile_import_service_test.dart`** *(create/extend)*:
   - `supportedImportMethods_returnsPasteAndManualOnly`
   - `canPickConfigurationFile_returnsFalse`
   - `pickConfigurationFile_returnsFailureWithoutThrowing`
   - `scanQrCode_returnsFailureWithoutThrowing`
3. **`packages/openfin_player/test/data/youtube_iframe_player_engine_test.dart`** *(extend)*:
   - `openMedia_customTvRefererHeader_sendsConfiguredReferer`
   - `openMedia_defaultRefererHeader_preservesMobileReferer`
4. **`apps/openfin_tv/test/data/tv_player_device_control_service_test.dart`** *(create)*:
   - `isPipSupported_returnsFalseSuccess`
   - `enterPictureInPicture_returnsUnsupportedFailure`
   - `setSessionBrightness_returnsNoopSuccess`

### 7.2 Widget Tests
1. **`packages/openfin_design_system/test/components/focus/glass_focus_frame_widget_test.dart`** *(create)*:
   - `build_whenFocusedOnTv_displaysPrimaryFocusBorderAndScale`
   - `build_whenReducedMotionActive_suppressesFocusScaleButKeepsBorder`
   - `build_whenReducedTransparencyActive_omitsGlowAndKeepsOpaqueBorder`
2. **`packages/openfin_design_system/test/layout/glass_navigation_rail_widget_test.dart`** *(create)*:
   - `build_collapsibleRail_expandsOnFocusAndCollapsesWhenContentFocused`
   - `build_nonCollapsibleRail_remainsExpandedWithoutFocus`
   - `build_emptyOrShrunkDestinations_clampsSelectionWithoutThrowing`
   - `onKeyEvent_dpadSelectAndRight_activatesDestinationAndMovesFocusToContent`
3. **`packages/openfin_design_system/test/layout/glass_tv_overscan_frame_widget_test.dart`** *(create)*:
   - `build_overscanEnabled_applies48x27Padding`
   - `build_overscanDisabled_collapsesPaddingToZero`
4. **`packages/openfin_design_system/test/layout/adaptive_expandable_detail_scaffold_test.dart`** *(extend)*:
   - `build_fullscreenModeOn960x540_rendersFullscreenDetailInsteadOfSplit`
   - `closeDetail_fullscreenMode_restoresFocusToOriginatingControl`
5. **`packages/openfin_design_system/test/components/controls/glass_browse_top_control_bar_widget_test.dart`** *(extend)*:
   - `build_refreshVisible_rendersFocusableRefreshButtonAndTriggersCallback`
6. **`packages/features/feature_settings/test/presentation/widgets/modules/settings_sections_flags_tab_widget_test.dart`** *(extend)*:
   - `build_tvPlatform_showsTvFlagsAndHidesMobileCastFlags`
   - `build_mobilePlatform_showsMobileCastFlagsAndHidesTvFlags`
   - `areAllDefaults_staleOutOfPlatformOverride_remainsTrue`
7. **`packages/features/feature_settings/test/presentation/widgets/appearance/settings_appearance_accessibility_tab_widget_test.dart`** *(extend)*:
   - `build_tvPlatform_showsOverscanToggleAndUpdatesFlagLive`
   - `build_mobilePlatform_hidesTvOverscanToggle`
8. **`packages/features/feature_settings/test/presentation/widgets/integrations/network/wireguard_setup_methods_grid_widget_test.dart`** *(extend)*:
   - `build_tvSupportedMethods_hidesFileImportAndQrScanShowsPasteAndManualOnly`
   - `build_mobileSupportedMethods_showsAllFourMethods`
9. **`apps/openfin_tv/test/presentation/pages/openfin_tv_modular_shell_page_test.dart`** *(create)*:
   - `bootstrap_at960x540_rendersOverscanAndDynamicNavigationRail`
   - `dpadBack_fromContentToRailToExitDialog_followsLayeredBackContract`
   - `toggleOverscanFlagLive_immediatelyRemovesAndRestoresOverscanPadding`
   - `toggleCollapsibleRailFlagLive_switchesBetweenAutoCollapseAndPersistentExpanded`
   - `toggleCatalogueModuleOffLive_removesRailItemAndRedirectsSafely`
   - `selectMediaInCatalogueAndLibrary_opensFullscreenDetailWhileSettingsStaysSplit`
   - `switchLocaleLive_enToFr_updatesRailAndExitDialogStrings`

### 7.3 Build & Packaging Verification Commands
1. `melos bootstrap`
2. `melos run format:check`
3. `melos run verify:boundaries`
4. `melos run analyze`
5. `melos run test`
6. Native WireGuard multi-ABI compilation (`tool/build_wireguard_native.ps1 -Target android`) verifying `armeabi-v7a`, `arm64-v8a`, and `x86_64` `.so` outputs in both `apps/openfin_tv` and `apps/openfin_mobile`.
7. Multi-ABI Android TV APK build (`cd apps/openfin_tv && flutter build apk --release`) + APK zip inspection confirming all 3 `lib/<abi>/libopenfin_wg_netstack.so` entries are packaged.

---

## 8. Execution Order

1. **Step 1 (`openfin_core`):** Implement `OpenfinAppPlatform`, `WireguardImportMethod`, new TV `FeatureFlagIds`, `featureFlagUnsupportedOnPlatform` error constants, platform-scoped `FeatureFlagDefinition` / `FeatureFlagState` / `PersistentFeatureFlagService`, and `WireguardProfileImportService` capability properties; export via barrel & update `README.md`.
2. **Step 2 (`openfin_design_system`):** Implement `OpenfinFocusTokens`, `OpenfinFormFactor`, `OpenfinLayoutScope`, `GlassFocusFrameWidget`, `GlassTvOverscanFrameWidget`, `GlassNavigationRailWidget`, `GlassNavigationRailItemWidget`, `AdaptiveDetailPresentationMode.fullscreen` + focus restoration, D-Pad Refresh in `GlassBrowseTopControlBarWidget`, and focus upgrades across all shared interactive Glass widgets & dialogs; export via barrel & update `README.md`.
3. **Step 3 (`openfin_player`):** Add configurable `refererHeaderValue` (`tvRefererHeaderValue`) across `YoutubeEmbedScriptBuilder`, `YoutubeIframePlayerEngine`, `HybridTrailerPlayerEngine`, and `HybridTrailerPlayerEngineFactory`; update `README.md`.
4. **Step 4 (`feature_player`, `feature_catalogue`, `feature_library`, `feature_settings`):**
   - Reclassify mobile-only Cast flags in `feature_player`.
   - Wire TV fullscreen detail & D-Pad Refresh controls + EN/FR `l10n` in `feature_catalogue` and `feature_library`.
   - Wire `openfinAppPlatformProvider`, TV-only flags, visible-flag filtering, TV Overscan toggle in Accessibility, D-Pad `FeatureFlagTileWidget`, TV-filtered `WireguardSetupMethodsGridWidget`, and EN/FR `l10n` in `feature_settings`.
5. **Step 5 (`apps/openfin_mobile`):** Wire explicit `OpenfinAppPlatform.mobile`, `MobileWireguardProfileImportService.supportedImportMethods`, and new EN/FR error key; confirm zero mobile regressions.
6. **Step 6 (`apps/openfin_tv` + Root Workspace):** Register `apps/openfin_tv` in root `pubspec.yaml`; scaffold Dart composition root, TV services, router, `OpenfinTvModularShellPage` (with layered `BACK` & Exit dialog), EN/FR `l10n`, Android Gradle/Manifest/Kotlin (`MainActivity.kt`, `OpenfinNetworkMonitorBridge.kt`), and launcher icons + `320×180dp` TV banner from `assets/branding/openfin_icon_tv.png`.
7. **Step 7 (Native Multi-ABI Build Scripts, ADR-0016 & `docs/BUILD.md`):** Update `tool/build_wireguard_native.{ps1,sh}`, update `docs/BUILD.md`, and write `docs/adr/0016-android-tv-shell-dpad-focus-and-platform-scoped-feature-flags.md`.
8. **Step 8 (Targeted Tests & Full Verification):** Write all planned unit & widget tests, compile multi-ABI native WireGuard libraries, run `melos run format:check`, `verify:boundaries`, `analyze`, `test`, and verify the multi-ABI `apps/openfin_tv` APK.

# Implementation Plan — Harmonize and Simplify UI/UX Across Openfin (#32)

> **Tracking & Workspace**
> - **GitHub Issue:** [#32](https://github.com/NottarJohnny/Openfin/issues/32)
> - **Branch & Worktree:** `refactor/32-ui-ux-harmonization` at `C:\Users\johnn\Documents\DEV\openfin-worktrees\refactor-32-ui-ux-harmonization`

---

## 1. Architectural Impact & Dependencies

- **Packages Created:** None.
- **Packages Modified:**
  - `packages/openfin_design_system` (new zero-blur `GlassNavigationPillTileWidget`, responsive full-width pill bar with `autoCollapseInactiveLabels` on `GlassSegmentedControlWidget<T>` / `GlassSegmentedItemWidget<T>` / `GlassTabbedDetailScaffoldWidget<T>`, global pill/circle geometry alignment for buttons and badges, **Warm Alabaster Cinema** light theme token calibration in `OpenfinThemeBuilder`, Dartdoc updates, `README.md`, and targeted widget/unit tests)
  - `packages/features/feature_settings` (streamlined capsule-pill category navigation via `GlassNavigationPillTileWidget`, removal of `SettingsCategoryItem.subtitle` and redundant Settings Master header, pill geometry on all Settings segmented controls, vertical stacking of component selector + live carousel preview across all viewports, EN + FR localization cleanup & regeneration, `README.md`, and updated/new widget tests)
  - `packages/features/feature_catalogue` (removal of duplicate `detailTitle` passed to `AdaptiveExpandableDetailScaffold` and test updates)
  - `packages/features/feature_library` (removal of duplicate `detailTitle` passed to `AdaptiveExpandableDetailScaffold` and test updates)
- **Dependency Graph Check:** Strictly compliant with `.agents/rules/architecture.md`:
  - `openfin_design_system`: zero internal Openfin dependencies (Flutter + `material_ui` only).
  - `feature_settings`, `feature_catalogue`, `feature_library`: depend only on `openfin_core` and `openfin_design_system` (zero horizontal feature imports, zero concrete connector imports, barrel-only imports).
- **ADR Required:** **No** — no package boundary changes, no new third-party dependencies, and no changes to core Request/Result or ModuleRegistry contracts.

---

## 2. Exact File & Class Inventory (1 Class Per File)

### 2.1 `packages/openfin_design_system`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_navigation_pill_tile_widget.dart` | `GlassNavigationPillTileWidget` | Zero-blur capsule-pill (`OpenfinRadius.pill`) Master navigation item (icon + single-line label, optional `selectedIcon`, no subtitle, no chevron, `>= 48dp` height, Reduced Motion & Reduced Transparency compliant) |
| MODIFY | `barrel` | `packages/openfin_design_system/lib/openfin_design_system.dart` | — | Export `GlassNavigationPillTileWidget` |
| MODIFY | `components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_segmented_control_widget.dart` | `GlassSegmentedControlWidget<T>` | Add `bool autoCollapseInactiveLabels = false` with `LayoutBuilder` + `TextPainter` fit detection and responsive fallback |
| MODIFY | `components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_segmented_item_widget.dart` | `GlassSegmentedItemWidget<T>` | Omit `112dp` `_maxActiveLabelWidth` cap when `expandItems && showLabelOnlyWhenSelected` so expanded active pills use full remaining width |
| MODIFY | `layout` | `packages/openfin_design_system/lib/src/layout/glass_tabbed_detail_scaffold_widget.dart` | `GlassTabbedDetailScaffoldWidget<T>` | Remove `Align` + horizontal `SingleChildScrollView`; render full-width `GlassSegmentedControlWidget<T>(isPill: true, autoCollapseInactiveLabels: true)` |
| MODIFY | `components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_action_button_widget.dart` | `GlassActionButtonWidget` | Align `Material.shape` and `InkWell.borderRadius` from `OpenfinRadius.medium` to `OpenfinRadius.pill` |
| MODIFY | `components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_icon_action_button_widget.dart` | `GlassIconActionButtonWidget` | Align `Material.shape` to `CircleBorder(side: ...)` and `InkWell` to `customBorder: const CircleBorder()` |
| MODIFY | `components/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/collapsible_synopsis_text_widget.dart` | `CollapsibleSynopsisTextWidget` | Align toggle `InkWell.borderRadius` from `OpenfinRadius.extraSmall` to `OpenfinRadius.pill` |
| MODIFY | `components/feedback` | `packages/openfin_design_system/lib/src/components/feedback/glass_status_badge_widget.dart` | `GlassStatusBadgeWidget` | Align badge `borderRadius` from `OpenfinRadius.extraSmall` to `OpenfinRadius.pill` (preserve all colors) |
| MODIFY | `components/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_language_pill_widget.dart` | `MediaDetailLanguagePillWidget` | Align pill `borderRadius` from `OpenfinRadius.extraSmall` to `OpenfinRadius.pill` (preserve all colors) |
| MODIFY | `components/media` | `packages/openfin_design_system/lib/src/components/media/full_bleed_media_poster_card_widget.dart` | `FullBleedMediaPosterCardWidget` | Align top-left rating badge `borderRadius` from `OpenfinRadius.extraSmall` to `OpenfinRadius.pill` (preserve all colors) |
| MODIFY | `components/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_skeleton_widget.dart` | `MediaDetailSkeletonWidget` | Align metadata pill shimmers (`extraSmall` -> `pill`) and action button shimmers (`medium` -> `pill`) |
| MODIFY | `theme` | `packages/openfin_design_system/lib/src/theme/openfin_theme_builder.dart` | `OpenfinThemeBuilder` | Calibrate Light theme to **Warm Alabaster Cinema** tokens and `GlassSurfaceStyle` tiers while keeping Dark Cinema 100% untouched |
| MODIFY | `theme` | `packages/openfin_design_system/lib/src/theme/openfin_glass_theme_extension.dart` | `OpenfinGlassThemeExtension` | Update canvas color Dartdoc reference to Warm Alabaster Cinema (`#E4E0DA`) |
| MODIFY | `components/media` | `packages/openfin_design_system/lib/src/components/media/media_spotlight_backdrop_card_widget.dart` | `MediaSpotlightBackdropCardWidget` | Update Light theme Dartdoc reference to Warm Alabaster Cinema |
| MODIFY | `docs` | `packages/openfin_design_system/README.md` | — | Document `GlassNavigationPillTileWidget` and Warm Alabaster Cinema light theme |

### 2.2 `packages/features/feature_settings`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `domain/models` | `packages/features/feature_settings/lib/src/domain/models/settings_category_item.dart` | `SettingsCategoryItem` | Remove unused `subtitle` field, parameter, equality, and `hashCode` component |
| MODIFY | `presentation/pages` | `packages/features/feature_settings/lib/src/presentation/pages/settings_module_page.dart` | `SettingsModulePage` | Remove `subtitle:` arguments from all 5 `SettingsCategoryItem` entries |
| MODIFY | `presentation/widgets/navigation` | `packages/features/feature_settings/lib/src/presentation/widgets/navigation/settings_category_list_widget.dart` | `SettingsCategoryListWidget` | Remove `GlassSectionHeaderWidget` & unused l10n import; switch to `GlassNavigationPillTileWidget` with outlined `icon` + filled `selectedIcon` preserving `ValueKey('settings_category_${category.categoryId}')` |
| MODIFY | `presentation/widgets/appearance` | `packages/features/feature_settings/lib/src/presentation/widgets/appearance/settings_appearance_theme_tab_widget.dart` | `SettingsAppearanceThemeTabWidget` | Pass `isPill: true`, `autoCollapseInactiveLabels: true`, and `selectedIcon` variants on `GlassSegmentedControlWidget<OpenfinThemeMode>` |
| MODIFY | `presentation/widgets/appearance` | `packages/features/feature_settings/lib/src/presentation/widgets/appearance/settings_appearance_language_tab_widget.dart` | `SettingsAppearanceLanguageTabWidget` | Pass `isPill: true` on `GlassSegmentedControlWidget<OpenfinLanguagePreference>` |
| MODIFY | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/media_carousel_live_preview_widget.dart` | `MediaCarouselLivePreviewWidget` | Pass `isPill: true` on `GlassSegmentedControlWidget<MediaCarouselPreviewMode>` |
| MODIFY | `presentation/widgets/integrations` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/seerr_connection_form_widget.dart` | `SeerrConnectionFormWidget` | Pass `isPill: true`, `autoCollapseInactiveLabels: true` on `GlassSegmentedControlWidget<SeerrAuthMode>` |
| MODIFY | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/component_variants_section_widget.dart` | `ComponentVariantsSectionWidget` | Remove landscape side-by-side `Row` (`isSplitLayout && hasMediaCarouselSlot`) and unused `_selectorColumnFlex`/`_previewColumnFlex` constants so selector + live preview always stack vertically |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` & `app_fr.arb` | — | Remove 7 unused Settings Master header & category subtitle keys and regenerate via `flutter gen-l10n` |
| MODIFY | `docs` | `packages/features/feature_settings/README.md` | — | Document pill navigation, responsive pill tabs, and vertical UI Components preview stacking |

### 2.3 `packages/features/feature_catalogue` & `packages/features/feature_library`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `presentation/pages` | `packages/features/feature_catalogue/lib/src/presentation/pages/catalogue_module_page.dart` | `CatalogueModulePage` | Remove redundant `detailTitle: selectedItem?.title` from `AdaptiveExpandableDetailScaffold` |
| MODIFY | `presentation/pages` | `packages/features/feature_library/lib/src/presentation/pages/library_module_page.dart` | `LibraryModulePage` | Remove redundant `detailTitle: selectedItem?.title` from `AdaptiveExpandableDetailScaffold` |

---

## 3. Reusable Component Extraction & Design System Invariants

- **`GlassNavigationPillTileWidget`** is domain-agnostic and reusable across any Master navigation list (starting with Settings categories), so it is placed directly in `packages/openfin_design_system` and exported from the public barrel.
- **Zero `Widget _build...()` helper methods** across all modified and newly created widgets.
- **GPU Blur Budget (`<= 2` active `BackdropFilter` layers):** `GlassNavigationPillTileWidget`, `GlassSegmentedControlWidget`, and `GlassTabbedDetailScaffoldWidget` introduce zero `BackdropFilter` layers.
- **Accessibility:** All interactive pills, segmented controls, and icon buttons enforce `>= 48dp` (`OpenfinSpacing.minimumTouchTarget`) hit targets, semantic roles/labels, WCAG 2.1 AA (`>= 4.5:1`) contrast via `OpenfinContrastResolver`, Reduced Motion (`OpenfinMotion.instant`), and Reduced Transparency high-contrast opaque fallbacks.

---

## 4. Responsive Full-Width Pill Bar Algorithm (`autoCollapseInactiveLabels`)

When `expandItems && autoCollapseInactiveLabels` is enabled on `GlassSegmentedControlWidget<T>` (default `false` so `GlassBrowseTopControlBarWidget` remains untouched):
1. A `LayoutBuilder` sits **inside** `GlassSurfaceWidget`'s `child` so `constraints.maxWidth` equals the exact inner track width.
2. Compute `slotWidth = constraints.maxWidth / options.length`.
3. Measure every `option.label` using `TextPainter(text: TextSpan(text: option.label, style: textTheme.labelLarge), maxLines: 1, textDirection: Directionality.of(layoutContext), textScaler: MediaQuery.textScalerOf(layoutContext))..layout()` and immediately call `dispose()`.
4. Required width per option in all-labels mode:
   `horizontalPadding (28dp pill / 16dp std) + (option.icon != null ? compactIconSize (16dp) + extraExtraSmall (4dp) : 0) + labelWidth + _labelFitSafetyMargin (4dp)`.
5. **All-labels mode (`effectiveShowLabelOnlyWhenSelected = false`)**: active when `constraints.maxWidth.isFinite`, `slotWidth >= OpenfinSpacing.minimumTouchTarget`, and every option satisfies `requiredWidth <= slotWidth`; all `N` segments render in equal `Expanded` slots.
6. **Collapsed fallback (`effectiveShowLabelOnlyWhenSelected = true`)**: active when any option exceeds `slotWidth` and at least one option has an icon:
   - When `constraints.maxWidth >= options.length * OpenfinSpacing.minimumTouchTarget`: wrap **only the selected segment** (and any iconless segment) in `Expanded`, while inactive icon-only segments render intrinsically at `>= 48dp` width (`minWidth: OpenfinSpacing.minimumTouchTarget`). The active segment omits the `112dp` `_maxActiveLabelWidth` cap so long localized labels (e.g. French tabs on `320dp` viewports) span cleanly without truncation.
   - **Extreme narrow fallback** (`constraints.maxWidth < options.length * OpenfinSpacing.minimumTouchTarget`): all segments fall back to equal `Expanded` slots to prevent Flutter `RenderFlex` overflow exceptions.

---

## 5. Global Button & Badge Geometry Alignment

- **Action Buttons (`GlassActionButtonWidget`)**: `OpenfinRadius.medium` -> `OpenfinRadius.pill` on both `Material.shape` and `InkWell.borderRadius`.
- **Icon Action Buttons (`GlassIconActionButtonWidget`)**: `RoundedRectangleBorder(OpenfinRadius.medium)` -> `CircleBorder(side: ...)` on `Material.shape` and `customBorder: const CircleBorder()` on `InkWell`.
- **Synopsis Toggle (`CollapsibleSynopsisTextWidget`)**: `OpenfinRadius.extraSmall` -> `OpenfinRadius.pill` on ink ripple.
- **Status Badges (`GlassStatusBadgeWidget`), Language Pills (`MediaDetailLanguagePillWidget`), Poster Rating Pill (`FullBleedMediaPosterCardWidget`)**: `OpenfinRadius.extraSmall` -> `OpenfinRadius.pill` while preserving all semantic and theme colors.
- **Detail Skeleton (`MediaDetailSkeletonWidget`)**: metadata pill shimmers (`extraSmall` -> `pill`) and action button shimmers (`medium` -> `pill`).

---

## 6. Light Theme — "Warm Alabaster Cinema" Token Table (`OpenfinThemeBuilder`)

All Dark Cinema tokens remain 100% untouched. Light theme tokens are calibrated as follows:

| Token | Value | Role |
| :--- | :--- | :--- |
| `_lightCanvasColor` | `Color(0xFFE4E0DA)` | Warm alabaster base canvas |
| `_lightBaseSurfaceColor` | `Color(0xFFF6F4F0)` | Primary warm off-white surface |
| `_lightSurfaceContainerHighColor` | `Color(0xFFDDD8CF)` | Elevated tonal container surface |
| `_lightPrimaryTextColor` | `Color(0xFF181512)` | Primary espresso ink |
| `_lightSecondaryTextColor` | `Color(0xFF4A433C)` | Secondary muted warm ink |
| `_lightPositiveColor` | `Color(0xFF047857)` | Semantic positive / available |
| `_lightWarningColor` | `Color(0xFFB45309)` | Semantic warning / pending |
| `_lightInfoColor` | `Color(0xFF0369A1)` | Semantic informational |
| `_lightDangerColor` | `Color(0xFFB91C1C)` | Semantic danger / error |
| Ambient Glow Alphas | `0.14` / `0.11` / `0.09` | Primary / Secondary / Tertiary glow alpha |
| `subtleSurface` | Fill `0xE6FDFCFA` (opaque `0xFFFDFCFA`), Border `0x29181512` (opaque `0xFFB8B0A4`), Highlight `0x66FFFFFF`, Shadow `0x12181512` (blur `10`, offset `(0, 4)`) | Zero-blur nested cards & items |
| `regularSurface` | Fill `0xDBF6F4F0` (opaque `0xFFF6F4F0`), Border `0x24181512` (opaque `0xFFC4BDB3`), Highlight `0x80FFFFFF`, Shadow `0x1A181512` (blur `22`, offset `(0, 8)`) | Master/Detail structural Glass panes |
| `elevatedSurface` | Fill `0xF0FFFFFF` (opaque `0xFFFFFFFF`), Border `0x2E181512` (opaque `0xFFAAA194`), Highlight `0x99FFFFFF`, Shadow `0x24181512` (blur `26`, offset `(0, 10)`) | Modals, dialogs & overlays |
| `dockSurface` | Fill `0xF0FFFFFF` (opaque `0xFFFFFFFF`), Border `0x33181512` (opaque `0xFF9E9588`), Highlight `0xA6FFFFFF`, Shadow `0x2B181512` (blur `28`, offset `(0, 10)`) | Floating Glass Dock pill |
| Scrim Stops | Top `0x26181512`, Bottom `0xD9181512` | Dark-calibrated poster/hero readability scrims |

---

## 7. Localization Cleanup (`feature_settings`)

Remove the 7 unused EN + FR ARB keys from `app_en.arb` and `app_fr.arb` and regenerate `FeatureSettingsLocalizations` via `flutter gen-l10n`:
- `settingsHeaderTitle`
- `settingsHeaderSubtitle`
- `settingsCategoryAppearanceSubtitle`
- `settingsCategoryModulesSubtitle`
- `settingsCategoryIntegrationsSubtitle`
- `settingsCategoryComponentsSubtitle`
- `settingsCategoryDiagnosticsSubtitle`

---

## 8. Targeted Testing & Verification Plan

1. **`openfin_design_system`**:
   - New widget tests for `GlassNavigationPillTileWidget` (selected/unselected states, `selectedIcon` swap, `>= 48dp` height, zero `BackdropFilter`, Reduced Motion, Reduced Transparency).
   - Widget tests for `GlassSegmentedControlWidget(autoCollapseInactiveLabels: true)` across wide all-labels fit, narrow collapsed fallback (`320dp` × 4 French tabs with zero truncation and `>= 48dp` inactive touch targets), and extreme narrow fallback (zero overflow).
   - Updated tests for `GlassTabbedDetailScaffoldWidget`, `GlassActionButtonWidget` (`OpenfinRadius.pill`), `GlassIconActionButtonWidget` (`CircleBorder`), badges (`OpenfinRadius.pill`), and Warm Alabaster Cinema `OpenfinThemeBuilder` tokens & WCAG AA contrast.
2. **`feature_settings`**:
   - Update tests for `SettingsCategoryItem` (no `subtitle`), `SettingsCategoryListWidget` (`GlassNavigationPillTileWidget`, no Master header), pill segmented controls, and vertical stacking in `ComponentVariantsSectionWidget` across landscape & portrait viewports.
3. **`feature_catalogue` & `feature_library`**:
   - Verify `AdaptiveExpandableDetailScaffold` renders without duplicate `detailTitle` in the detail pane header.
4. **Workspace Quality Gates**:
   - `dart format --output=none --set-exit-if-changed .`
   - `melos run analyze` (0 errors, 0 warnings)
   - `melos run test` (100% green)

---

## 9. Execution Order

1. Implement `packages/openfin_design_system` (pill navigation tile, responsive segmented control, tabbed detail scaffold, global button/badge geometry, Warm Alabaster Cinema light theme, docs).
2. Implement `packages/features/feature_settings` (domain model, pill navigation, pill controls, vertical preview layout, ARB cleanup + `flutter gen-l10n`, docs).
3. Implement `packages/features/feature_catalogue` & `packages/features/feature_library` (remove duplicate `detailTitle`).
4. Write and update targeted unit & widget tests, then verify `dart format`, `melos run analyze`, and `melos run test`.
5. Run Code Review audit and archive this approved Implementation Plan in `specs/32-ui-ux-harmonization.md`.

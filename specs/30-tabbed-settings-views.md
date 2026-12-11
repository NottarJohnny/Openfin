# Implementation Plan — Reorganize Settings Views into Per-Theme Glass Tabs (#30)

> **Tracking & Workspace**
> - **GitHub Issue:** [#30](https://github.com/NottarJohnny/Openfin/issues/30) *(Functional Specification updated)*
> - **Draft PR:** [#33](https://github.com/NottarJohnny/Openfin/pull/33)
> - **Branch & Worktree:** `feat/30-tabbed-settings-views` at `C:\Users\johnn\Documents\DEV\openfin-worktrees\feat-30-tabbed-settings-views`

---

## 1. Architectural Impact & Dependencies

- **Packages Created:** None.
- **Packages Modified:**
  - `packages/openfin_core` (4 new `UiSlotIds` constants for per-tab `UI Components` extensibility, `README.md`)
  - `packages/openfin_design_system` (new zero-blur `GlassTabbedDetailScaffoldWidget<T>`, public barrel export, widget tests, `README.md`)
  - `packages/features/feature_settings` (EN + FR localization keys & generated delegates, tabbed detail views for Appearance & Language, Modules & Feature Flags, Integrations, and UI Components, 10 live Media Detail metadata pill switches, scoped confirmation-gated resets, navigation routing, widget tests, `README.md`)
  - `apps/openfin_mobile` (updated app widget test navigation for tabbed Settings views)
- **Dependency Graph Check:** Confirmed compliant with `.agents/rules/architecture.md`:
  - `openfin_core`: zero internal Openfin dependencies (pure Dart).
  - `openfin_design_system`: zero internal Openfin dependencies (Flutter + `material_ui` only).
  - `feature_settings`: depends only on `openfin_core` and `openfin_design_system` (zero horizontal imports to `feature_catalogue` or `feature_library`, zero concrete connector imports, barrel-only imports).
- **ADR Required:** **No** — no package boundary changes, no new third-party dependencies, and no new architectural patterns beyond extending the existing Glass pill tab bar and `UiSlotIds` contract.

---

## 2. Core Contracts (Requests, Results & Slot Identifiers)

All existing `openfin_core` domain contracts, `BaseRequest` subclasses, and `BaseResult` / `ObjectResult<T>` return types are reused without breaking changes:
- **`MediaDetailPreferencesService` / `mediaDetailPreferencesProvider`:**
  - Consumes `UpdateMediaDetailPreferencesRequest` with all 10 independent boolean pill visibility fields (`showReleaseYear`, `showRuntimeOrSeasons`, `showRating`, `showContentRating`, `showStatus`, `showGenres`, `showVideoQuality`, `showAudioQuality`, `showAudioLanguages`, `showSubtitleLanguages`) and `ResetMediaDetailPreferencesRequest`.
- **`ComponentVariantPreferencesService` / `componentVariantPreferencesProvider`:**
  - Consumes `SelectComponentVariantRequest` and `ResetComponentVariantRequest` (scoped per `slotId`: `ComponentSlotIds.mediaCarousel` on **General**, `ComponentSlotIds.mediaDetail` on **Media Detail**).
- **`ThemePreferencesService` / `themePreferencesProvider`:**
  - Consumes `ResetThemePreferencesRequest(resetReducedTransparency: false)` from **Appearance → Theme** so resetting Theme Mode and Accent Palette never alters **Accessibility → Reduced Transparency**.
- **`UiSlotIds`** (`packages/openfin_core/lib/src/domain/constants/ui_slot_ids.dart`):
  - Adds 4 additive per-tab extensible slot identifiers:
    - `UiSlotIds.settingsComponentsGeneral = 'settings.components.general'`
    - `UiSlotIds.settingsComponentsCatalogue = 'settings.components.catalogue'`
    - `UiSlotIds.settingsComponentsLibrary = 'settings.components.library'`
    - `UiSlotIds.settingsComponentsMediaDetail = 'settings.components.media_detail'`

---

## 3. Exact File & Class Inventory (1 Class Per File)

### 3.1 `packages/openfin_core`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `domain/constants` | `packages/openfin_core/lib/src/domain/constants/ui_slot_ids.dart` | `UiSlotIds` | Add `settingsComponentsGeneral`, `settingsComponentsCatalogue`, `settingsComponentsLibrary`, `settingsComponentsMediaDetail` |
| MODIFY | `docs` | `packages/openfin_core/README.md` | — | Document the 4 new `UiSlotIds` constants |

### 3.2 `packages/openfin_design_system`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `layout` | `packages/openfin_design_system/lib/src/layout/glass_tabbed_detail_scaffold_widget.dart` | `GlassTabbedDetailScaffoldWidget<T>` | Domain-agnostic, zero-blur Glass pill-tabbed detail pane shell with `SingleChildScrollView(scrollDirection: Axis.horizontal)` overflow protection (`>= 48dp` touch targets on `320dp+` viewports) and `hideTabBarWhenSingleTab: true` |
| MODIFY | `barrel` | `packages/openfin_design_system/lib/openfin_design_system.dart` | — | Export `GlassTabbedDetailScaffoldWidget` |
| MODIFY | `docs` | `packages/openfin_design_system/README.md` | — | Document `GlassTabbedDetailScaffoldWidget` under Layout exports |

### 3.3 `packages/features/feature_settings`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` | — | Add EN strings for all tab labels, Catalogue/Library empty states, 10 Media Detail pill titles + subtitles, and scoped reset confirmation dialogs |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/app_fr.arb` | — | Add matching natural FR translations for every new key |
| MODIFY | `l10n/generated` | `packages/features/feature_settings/lib/src/l10n/generated/feature_settings_localizations*.dart` | `FeatureSettingsLocalizations` (+ `En`/`Fr`) | Regenerated via `flutter gen-l10n` |
| CREATE | `presentation/widgets/appearance` | `packages/features/feature_settings/lib/src/presentation/widgets/appearance/settings_appearance_tab.dart` | `SettingsAppearanceTab` | Enum (`theme`, `language`, `accessibility`) |
| CREATE | `presentation/widgets/appearance` | `packages/features/feature_settings/lib/src/presentation/widgets/appearance/settings_appearance_theme_tab_widget.dart` | `SettingsAppearanceThemeTabWidget` | Scrollable Theme Mode + 3-Role Accent Palette presets/swatches + WCAG AA badges + scoped Theme Reset (`resetReducedTransparency: false`) |
| CREATE | `presentation/widgets/appearance` | `packages/features/feature_settings/lib/src/presentation/widgets/appearance/settings_appearance_language_tab_widget.dart` | `SettingsAppearanceLanguageTabWidget` | Scrollable live `System` / `English` / `Français` language selector |
| CREATE | `presentation/widgets/appearance` | `packages/features/feature_settings/lib/src/presentation/widgets/appearance/settings_appearance_accessibility_tab_widget.dart` | `SettingsAppearanceAccessibilityTabWidget` | Scrollable Reduced Transparency switch, OS High Contrast notice, and `UiSlotIds.settingsAppearance` slot host (including opt-in Glass Surface Gallery) |
| MODIFY | `presentation/widgets/appearance` | `packages/features/feature_settings/lib/src/presentation/widgets/appearance/settings_appearance_detail_view.dart` | `SettingsAppearanceDetailView` | Stateful tabbed view hosting `GlassTabbedDetailScaffoldWidget<SettingsAppearanceTab>` |
| CREATE | `presentation/widgets/modules` | `packages/features/feature_settings/lib/src/presentation/widgets/modules/settings_modules_tab.dart` | `SettingsModulesTab` | Enum (`modules`, `sections`) |
| CREATE | `presentation/widgets/modules` | `packages/features/feature_settings/lib/src/presentation/widgets/modules/settings_modules_flags_tab_widget.dart` | `SettingsModulesFlagsTabWidget` | Scrollable Level-1 module flags + Reset to Defaults button |
| CREATE | `presentation/widgets/modules` | `packages/features/feature_settings/lib/src/presentation/widgets/modules/settings_sections_flags_tab_widget.dart` | `SettingsSectionsFlagsTabWidget` | Scrollable Level-2 section/capability flags + Reset to Defaults button + `UiSlotIds.settingsModules` slot host |
| MODIFY | `presentation/widgets/modules` | `packages/features/feature_settings/lib/src/presentation/widgets/modules/settings_modules_detail_view.dart` | `SettingsModulesDetailView` | Stateful tabbed view hosting `GlassTabbedDetailScaffoldWidget<SettingsModulesTab>` |
| CREATE | `presentation/widgets/integrations` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/settings_integrations_detail_view.dart` | `SettingsIntegrationsDetailView` | Dynamic pill-tabbed view for enabled Jellyfin, Seerr, and external `settings.integrations` entries with live flag-removal fallback, single-tab bar hiding, empty state, and `ModuleErrorBoundaryWidget` |
| CREATE | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/settings_components_tab.dart` | `SettingsComponentsTab` | Enum (`general`, `catalogue`, `library`, `mediaDetail`) |
| MODIFY | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/component_slot_family_card_widget.dart` | `ComponentSlotFamilyCardWidget` | Add backward-compatible optional `showResetButton = true` parameter |
| MODIFY | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/component_variants_section_widget.dart` | `ComponentVariantsSectionWidget` | Add backward-compatible optional `slotId` and `showResetButton = true` parameters |
| CREATE | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/settings_components_general_tab_widget.dart` | `SettingsComponentsGeneralTabWidget` | Scrollable `media.carousel` selector + live preview, confirmation-gated scoped reset, and `UiSlotIds.settingsComponentsGeneral` + legacy `UiSlotIds.settingsComponents` slot host |
| CREATE | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/settings_components_slot_tab_widget.dart` | `SettingsComponentsSlotTabWidget` | Reusable scrollable tab widget for Catalogue & Library tabs hosting `GlassSlotHostWidget` or localized `GlassEmptyStateWidget` |
| CREATE | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/media_detail_pills_toggle_list_widget.dart` | `MediaDetailPillsToggleListWidget` | All 10 live reactive `GlassSwitchTileWidget` switches wired to `mediaDetailPreferencesProvider` (strictly independent Audio Languages and Subtitle Languages) |
| CREATE | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/settings_components_media_detail_tab_widget.dart` | `SettingsComponentsMediaDetailTabWidget` | Scrollable non-blocking error banners, `MediaDetailPillsToggleListWidget`, `media.detail` variant card, confirmation-gated scoped reset (all 10 pills + `media.detail` variant), and `UiSlotIds.settingsComponentsMediaDetail` slot host |
| CREATE | `presentation/widgets/components` | `packages/features/feature_settings/lib/src/presentation/widgets/components/settings_components_detail_view.dart` | `SettingsComponentsDetailView` | Flag-gated (`settings.section.component_variants`) 4-tab view (`General`, `Catalogue`, `Library`, `Media Detail`) with fallback to `SettingsSlotCategoryDetailView` when disabled |
| MODIFY | `presentation/widgets/navigation` | `packages/features/feature_settings/lib/src/presentation/widgets/navigation/settings_category_detail_pane_widget.dart` | `SettingsCategoryDetailPaneWidget` | Route `integrations` → `SettingsIntegrationsDetailView` and `components` → `SettingsComponentsDetailView`; keep `diagnostics` unchanged |
| MODIFY | `docs` | `packages/features/feature_settings/README.md` | — | Document per-theme Glass pill tabs and per-tab `settings.components.*` slots |

---

## 4. Plugins, Feature Flags & UI Slots

- **No new feature flags required.** All existing flags remain live-reactive:
  - `module.settings` (`isCoreRequired: true`, locked ON).
  - `settings.section.component_variants`: disables/restores the 4-tab UI Components customization suite live (falling back to `SettingsSlotCategoryDetailView` with empty-state CTA to `Modules & Feature Flags` when disabled).
  - `component.carousel.spotlight_backdrop`: dynamically removes/restores the `16:9` Spotlight Backdrop option in **UI Components → General**.
  - `settings.integration.jellyfin` & `settings.integration.seerr`: dynamically add/remove integration tabs in **Integrations**, falling back safely to the remaining active tab (hiding the single-item tab bar) or the empty state when both are disabled.
  - `section.settings.glass_gallery`: toggles the experimental Glass Surface Gallery inside **Appearance & Language → Accessibility**.
  - `section.settings.diagnostics`: unchanged in **About & Diagnostics**.
- **UI Slots & Isolation:**
  - `settings.appearance` → **Appearance & Language → Accessibility**
  - `settings.modules` → **Modules & Feature Flags → Sections**
  - `settings.integrations` → **Integrations** dynamic tabs (each active tab wrapped in `ModuleErrorBoundaryWidget`)
  - `settings.components.general` (+ legacy `settings.components`), `settings.components.catalogue`, `settings.components.library`, `settings.components.media_detail` → per-tab `GlassSlotHostWidget` inside **UI Components**
  - `settings.diagnostics` → **About & Diagnostics** (unchanged)

---

## 5. Glass Design System, Reusable Components & Localization

- **Reusable Component Extraction:**
  - Domain-agnostic `GlassTabbedDetailScaffoldWidget<T>` promoted to `packages/openfin_design_system` (used across 4 Settings detail views and reusable across future tabbed detail panes).
  - Feature-scoped reusable widgets (`SettingsComponentsSlotTabWidget`, `MediaDetailPillsToggleListWidget`, and each per-tab content widget) extracted into dedicated `Widget` classes with 1 class per file and zero `Widget _build...()` helper methods.
- **GPU Blur & Accessibility Budget:**
  - Strictly `<= 2` active `BackdropFilter` layers simultaneously; zero `BackdropFilter` in `GlassTabbedDetailScaffoldWidget<T>`, pill tab bars, switch tiles, or cards.
  - Full Reduced Transparency, OS High Contrast, and Reduced Motion compliance.
  - Every scrollable tab applies `OpenfinSpacing.medium + context.openfinDockBottomInset` bottom padding so bottom controls clear `FloatingGlassDockWidget`.
- **Localization (`en` + `fr`):**
  - All tab labels, Catalogue/Library empty states, 10 Media Detail pill titles & subtitles, and General/Media Detail confirmation dialogs added to both `app_en.arb` and `app_fr.arb` with zero hardcoded strings.

---

## 6. Documentation Plan

- Update `packages/openfin_core/README.md`, `packages/openfin_design_system/README.md`, and `packages/features/feature_settings/README.md`.
- Full Dartdoc (`///`) on every new public class, enum, constructor, and field.
- Detailed `// WHY:` inline comments on horizontal scroll touch-target protection (`GlassTabbedDetailScaffoldWidget`), live integration flag-removal fallback (`SettingsIntegrationsDetailView`), and scoped reset invariants (`SettingsAppearanceThemeTabWidget`, `SettingsComponentsGeneralTabWidget`, `SettingsComponentsMediaDetailTabWidget`).
- Archive this approved plan in `specs/30-tabbed-settings-views.md`.

---

## 7. Targeted Test Plan

| Package | Test File | Coverage |
| :--- | :--- | :--- |
| `openfin_design_system` | `packages/openfin_design_system/test/layout/glass_tabbed_detail_scaffold_widget_test.dart` | Single-tab bar hiding, multi-tab pill switching, active-tab-only label expansion, `320dp` narrow portrait overflow safety with 4 French tabs, zero `BackdropFilter` budget, Reduced Motion & Reduced Transparency |
| `feature_settings` | `packages/features/feature_settings/test/presentation/widgets/components/settings_components_detail_view_test.dart` | 4 always-visible tabs, Catalogue & Library empty states + slot injection, all 10 Media Detail pill toggles (including strictly independent Audio vs Subtitle Languages), General & Media Detail confirmation-gated scoped resets (confirm + cancel), live `settings.section.component_variants` flag gating, EN + FR localization |
| `feature_settings` | `packages/features/feature_settings/test/presentation/widgets/integrations/settings_integrations_detail_view_test.dart` | Dual Jellyfin/Seerr tabs, live flag removal fallback (Seerr OFF → Jellyfin without single-tab bar), zero-integrations empty state, external `settings.integrations` slot tabs, `ModuleErrorBoundaryWidget` isolation |
| `feature_settings` | `packages/features/feature_settings/test/presentation/pages/settings_module_page_test.dart` | Updated for 3 Appearance tabs (`Theme`, `Language`, `Accessibility`), 2 Modules tabs (`Modules`, `Sections`), scoped Theme reset preserving Reduced Transparency, deep link `/settings/integrations`, and unchanged About & Diagnostics |
| `feature_settings` | `packages/features/feature_settings/test/presentation/widgets/integrations/jellyfin_integration_section_widget_test.dart` & `seerr_integration_section_widget_test.dart` | Updated for tabbed Integrations navigation inside `SettingsModulePage` |
| `openfin_mobile` | `apps/openfin_mobile/test/app/openfin_mobile_app_test.dart` | Updated for navigating to `Appearance → Language` and `Modules → Sections` tabs in full app integration tests |

---

## 8. Execution Order

1. `packages/openfin_core`: add 4 `UiSlotIds` constants + update `README.md`.
2. `packages/openfin_design_system`: create `GlassTabbedDetailScaffoldWidget<T>` + barrel export + update `README.md`.
3. `packages/features/feature_settings`: add EN + FR ARB strings and regenerate `flutter gen-l10n`.
4. `packages/features/feature_settings`: implement tabbed Presentation views (`appearance/`, `modules/`, `integrations/`, `components/`, `navigation/`) + update `README.md`.
5. Run `dart format`, `melos run analyze`, `melos run verify:boundaries`, and write/update targeted unit & widget tests across `openfin_design_system`, `feature_settings`, and `openfin_mobile`.
6. Archive approved Implementation Plan in `specs/30-tabbed-settings-views.md` and pass Code Review gate.

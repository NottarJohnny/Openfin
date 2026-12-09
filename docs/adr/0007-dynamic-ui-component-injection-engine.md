# ADR 0007 — Dynamic UI Component Injection Engine & Headless Variant Contracts

- **Status**: Accepted
- **Date**: 2026-12-09
- **Issue**: [#7](https://github.com/NottarJohnny/Openfin/issues/7)

---

## Context

Openfin serves users across phones, foldables, tablets, desktops, and future 10-foot TV screens with differing density and browsing preferences. Binding media lists (such as horizontal rails) or detail screens (such as Movie & Series detail panes in downstream issue `#13`) to a single hardcoded widget prevents users from tailoring visual presentation without duplicating business logic or state management.

At the same time, Openfin enforces strict architectural boundaries:
1. **`openfin_core` is 100% pure Dart** (zero Flutter SDK or UI imports).
2. **`openfin_design_system` is 100% pure UI** (zero `openfin_core`, connector, or feature dependencies).
3. **`feature_*` packages are horizontally isolated** and never import one another.
4. **Zero cold-start visual flash**: Persisted user visual choices must hydrate before Frame 1 alongside Theme, Language, and Feature Flags (`ADR-0005`).
5. **Resilience & GPU Budget**: A rendering failure in a non-default visual variant must never crash the shell or dock, and scrolling media variants must preserve the `<= 2` active `BackdropFilter` layer budget (zero blur inside scrolling cards).

---

## Decision

We adopt a **Headless Contract + Pluggable Component Variant Registry** architecture split cleanly across Openfin's existing monorepo layers:

1. **Pure-Dart Component Registry & Preferences (`packages/openfin_core`)**:
   - **Typed Slots & Variants**: `ComponentSlotIds` (starting with `media.carousel` and reserving `media.detail` for `#13`), `ComponentVariantIds`, `ComponentSlotDescriptor`, `ComponentVariantDescriptor`, and immutable `ComponentVariantPreferences` (`Map<String, String>` keyed by `slotId`).
   - **`ComponentRegistry`**: Validates at composition time that every slot ID and variant ID is unique, every variant targets a registered slot, and **every registered slot declares exactly one unconditional default variant (`isDefault: true`, `featureFlagId: null`)**.
   - **Deterministic, Non-Destructive Resolution (`resolveActiveVariant`)**:
     1. If the master customization flag (`FeatureFlagIds.settingsSectionComponentVariants`) is `false`, resolve to the slot's default variant without erasing saved preferences.
     2. If no persisted selection exists for `slotId`, or the persisted variant ID is unknown/retired, silently resolve to the default variant.
     3. If the persisted variant's `featureFlagId` evaluates to `false`, silently resolve to the default variant without erasing the saved preference (toggling the flag back ON restores the user's choice automatically).
   - **Typed Persistence & Pre-First-Frame Hydration**: `ComponentVariantPreferencesService` and `PersistentComponentVariantPreferencesService` persist selections under `OpenfinStorageKeys.componentVariants` (`openfin.component_variants.v1`) via `BaseRequest`/`ObjectResult<ComponentVariantPreferences>` contracts with strict JSON schema validation and `partialSuccess` corruption recovery. `LocalStartupPreferencesHydrationService` hydrates component variant selections in parallel with theme, language, and feature flags before Frame 1.

2. **Pure-UI Headless Contracts & Variants (`packages/openfin_design_system`)**:
   - Each customizable component family defines an immutable pure-UI headless contract (starting with `MediaCarouselContract` and `MediaCarouselItemData`). Every visual variant for that family consumes the exact same contract, guaranteeing identical data flow, loading/empty states, pagination hooks, and selection callbacks.
   - `MediaCarousel` ships two zero-blur Glass variants:
     - `ClassicPosterRailCarouselWidget` (`2:3` vertical poster rail, default fallback).
     - `SpotlightBackdropCarouselWidget` (`16:9` cinematic spotlight backdrop carousel with `GlassReadabilityScrimWidget`, peeking `PageView`, and Reduced-Motion-aware focus scale).
   - `ComponentVariantHostWidget` wraps every injected variant inside `ModuleErrorBoundaryWidget` keyed by `slotId + variantId`. When a non-default variant throws during build, the boundary exposes both **Retry** and **Reset to Default Variant** (via the optional secondary recovery action added to `ModuleErrorBoundaryWidget`).

3. **Reactive Resolution & Settings Customization (`packages/features/feature_settings` & `apps/openfin_mobile`)**:
   - `SettingsModuleManifest` registers `settings.section.component_variants` (Level-2 section targeting `UiSlotIds.settingsComponents`, default ON) and `component.carousel.spotlight_backdrop` (capability flag depending on `settings.section.component_variants`, default ON).
   - Riverpod providers (`componentRegistryProvider`, `componentVariantPreferencesProvider`, `resolvedComponentVariantProvider(slotId)`, `availableComponentVariantsProvider(slotId)`) enable live hot-swapping across all mounted hosts without reloading network data or losing widget state.
   - `OpenfinMobileBootstrap` wires `PersistentComponentVariantPreferencesService` and `DefaultComponentCatalog.buildRegistry()` into pre-first-frame hydration and `ProviderScope` overrides.

---

## Consequences

- **Positive**:
  - Adding future customizable component families (starting with `media.detail` in `#13`) requires only registering a new `ComponentSlotDescriptor` + variants in `DefaultComponentCatalog`, defining its headless UI contract in `openfin_design_system`, and rendering through `ComponentVariantHostWidget` — **Settings → UI Components** automatically lists the new family without structural changes.
  - Preserves 100% pure-Dart `openfin_core` and 100% `openfin_core`-free `openfin_design_system`.
  - Guarantees zero cold-start variant flash, zero crash propagation on broken non-default variants, and zero `BackdropFilter` overhead inside scrolling carousels.
- **Trade-offs**:
  - Variant IDs (`String` constants) map to concrete Flutter widget constructors via a lightweight presentation factory (`MediaCarouselVariantWidgetFactory`) rather than storing `WidgetBuilder` closures inside `openfin_core`, adding one small switch per component family in exchange for preserving strict core/UI package isolation.

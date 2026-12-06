# ADR-0003: Dark Cinema Liquid Glass Design System & GPU Blur Budget

- **Status:** Accepted
- **Date:** 2026-12-06
- **Issue / PR:** Issue #3 / PR #4

## Context

Phase 1 of Openfin (formerly named Playfin prior to this rebrand to avoid naming collision with an unrelated PS4 client) requires a shared, visually cohesive **Dark Cinema + Liquid Glass** UI foundation across smartphones, foldables, tablets, and future TV/Desktop/Web shells.

Without a dedicated design-system package, temporary styling tokens (`OpenfinMobileSpacing`, `OpenfinMobileRadius`, `OpenfinMobileBreakpoints`, `OpenfinMobileThemeBuilder`) lived directly inside `apps/openfin_mobile`, which cannot be shared with upcoming `packages/features/feature_*` modules. Additionally, unchecked use of Flutter's `BackdropFilter` inside scrolling lists or nested containers rapidly degrades frame pacing on mid-range mobile and TV GPUs and harms legibility for users requiring reduced transparency or high contrast.

## Decision

1. **Zero-Internal-Dependency Design System Package (`packages/openfin_design_system`)**:
   - Create `packages/openfin_design_system` as a pure Flutter UI package with **zero** internal Openfin dependencies (it MUST NOT depend on `openfin_core`, connectors, features, or apps).
   - Use `package:material_ui/material_ui.dart` (`material_ui: ^1.1.0`) rather than deprecated `package:flutter/material.dart` on Flutter 3.50+.
   - Expose all reusable tokens (breakpoints, spacing, radii, motion, typography, surface tiers, accent colors, WCAG 2.1 AA contrast resolution) and `OpenfinGlassThemeExtension` via `ThemeData` and `OpenfinThemeContextExtension`.
   - Keep `packages/openfin_design_system` 100% free of hardcoded user-facing strings; callers pass localized labels and tooltips from their shell or feature `l10n` bundles.

2. **Strict GPU Blur Budget (`<= 2` Active `BackdropFilter` Layers)**:
   - **Layer 0 (0 blur)**: `GlassAmbientBackdropWidget` renders GPU-friendly multi-point radial gradients driven by the 3-role accent palette (or active media tint).
   - **Layer 1 (1st blur)**: Floating Master and Detail panes inside `AdaptiveMasterDetailScaffold` render at `GlassSurfaceLevel.regular`. Offstage Master views on `compact` and inactive tabs remain `Offstage` (zero painted blur).
   - **Scrolling Lists & Embedded Previews (0 blur)**: `GlassCardWidget` and nested gallery samples render with `GlassSurfaceLevel.subtle` or `enableBlur: false` (translucent tint + 1px specular border, zero `BackdropFilter`).
   - **Layer 2 (2nd blur)**: `FloatingGlassDockWidget` renders at `GlassSurfaceLevel.dock` above content.

3. **Global Reduced Transparency & OS Accessibility Resolution**:
   - Combine the user's `OpenfinThemePreferences.reducedTransparency` preference (`openfin_core`) with Flutter's `MediaQuery.highContrastOf(context)` inside `OpenfinThemeContextExtension.isReducedTransparencyActive`.
   - When active, `GlassSurfaceWidget` completely omits `BackdropFilter` (`0` blur layers across the entire screen) and renders calibrated high-contrast opaque frosted fills while preserving Light/Dark mode, 3-role accents, and 1px border hierarchy.

4. **Modularity-Ready Generic Layout Primitives**:
   - `FloatingGlassDockWidget` accepts a generic `List<GlassDockDestination>` (with empty-list and index-clamping resilience) rather than hardcoding Openfin tabs, preparing for dynamic runtime `ModuleRegistry` integration in the next Phase 1 feature.
   - `AdaptiveMasterDetailScaffold` accepts generic `master`, `detail`, and `emptyDetail` widget slots so upcoming `OpenfinModule` screens and `ModuleErrorBoundaryWidget` wrappers mount without refactoring. Side-by-side `38% / 62%` split panes are strictly exclusive to landscape viewports (`viewportWidth > viewportHeight && viewportWidth >= 600dp`), keeping portrait tablets in comfortable single-pane Master -> Detail navigation with Back controls.

## Consequences

- **Positive**:
  - Feature modules (`feature_catalogue`, `feature_movies`, `feature_series`, `feature_settings`) and future platform shells share a single source of truth for Liquid Glass styling, WCAG 2.1 AA contrast, and Adaptive Master-Detail ergonomics.
  - Predictable 60/120fps scrolling on mobile and tablet hardware by structurally preventing per-card blur and >2 stacked blur layers.
  - Full compliance with accessibility preferences (user Reduced Transparency + OS High Contrast + `>= 48dp` touch targets + reduced motion).
- **Trade-offs**:
  - Composition roots (such as `apps/openfin_mobile`) maintain a thin mapper (`OpenfinMobileThemeMapper`) bridging pure-Dart `openfin_core` preference models to `openfin_design_system` Flutter types in order to preserve zero coupling between `openfin_design_system` and `openfin_core`.

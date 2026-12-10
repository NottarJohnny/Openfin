# `openfin_design_system`

Shared Flutter UI design system delivering Openfin's **Dark Cinema + Liquid Glass** visual tokens, WCAG 2.1 AA theme builder, adaptive layout primitives, and atomic Glass components.

## Responsibility
- Centralizes all reusable visual tokens (`OpenfinBreakpoint`, `OpenfinSpacing`, `OpenfinRadius`, `OpenfinMotion`, `OpenfinTypography`, `GlassSurfaceLevel`, `GlassButtonVariant`, `GlassStatusTone`).
- Builds calibrated Light Pearlescent and Dark Cinema `ThemeData` with `OpenfinGlassThemeExtension` and guaranteed WCAG 2.1 AA (`>= 4.5:1`) foreground contrast via `OpenfinContrastResolver`.
- Provides GPU-budgeted layout primitives (`GlassAmbientBackdropWidget`, `FloatingGlassDockWidget`, `GlassDockInsetScope`, `AdaptiveMasterDetailScaffold`, `GlassSinglePaneScaffold`) and zero-blur scrolling atomic Glass components grouped into thematic subfolders (`surfaces/`, `controls/`, `feedback/`, `media/`, `modularity/`).

## Public API Surface
Exported exclusively through `package:openfin_design_system/openfin_design_system.dart`:
- **Tokens**: `OpenfinBreakpoint`, `OpenfinSpacing`, `OpenfinRadius`, `OpenfinMotion`, `OpenfinTypography`, `GlassSurfaceLevel`, `GlassButtonVariant`, `GlassStatusTone`.
- **Theme**: `OpenfinAccentColors`, `OpenfinThemeConfiguration`, `OpenfinContrastResolver`, `GlassSurfaceStyle`, `OpenfinGlassThemeExtension`, `OpenfinThemeBuilder`, `OpenfinThemeContextExtension`.
- **Layout**: `GlassAmbientPalette`, `GlassAmbientBackdropWidget`, `GlassDockDestination`, `GlassDockInsetScope`, `FloatingGlassDockWidget`, `AdaptiveMasterDetailScaffold`, `AdaptiveExpandableDetailScaffold`, `GlassDetailPaneHeaderWidget`, `GlassSinglePaneScaffold`.
- **Components**: `GlassSurfaceWidget`, `GlassCardWidget`, `GlassActionButtonWidget`, `GlassBrowseTopControlBarWidget`, `GlassChipWidget`, `GlassFilterChipSelectorWidget`, `GlassIconBadgeButtonWidget`, `GlassRangeInputRowWidget`, `GlassSearchFieldWidget`, `GlassConfirmationDialogWidget`, `GlassModalDialogWidget`, `GlassShimmerBoxWidget`, `GlassStatusBadgeWidget`, `GlassSectionHeaderWidget`, `GlassNoticeBannerWidget`, `GlassPaginationFooterWidget`, `GlassSegmentedOption`, `GlassSegmentedControlWidget`, `GlassSelectableListTileWidget`, `GlassSlotEntry`, `GlassSlotHostWidget`, `ComponentVariantHostWidget`, `GlassSwitchTileWidget`, `GlassTextFieldWidget`, `GlassKeyValueRowWidget`, `GlassIntegrationStatusPanelWidget`, `GlassReadabilityScrimWidget`, `GlassEmptyStateWidget`, `GlassProgressBarWidget`, `ModuleErrorBoundaryWidget`, `MediaCarouselItemData`, `MediaCarouselContract`, `MediaArtworkSurfaceWidget`, `MediaPosterCardWidget`, `MediaPosterSkeletonCardWidget`, `FullBleedMediaPosterCardWidget` (with optional resume `progressFraction` and accessible `statusBadgeSemanticsLabel`), `FullBleedMediaPosterSkeletonCardWidget`, `FullBleedMediaPosterSkeletonGridWidget`, `MediaSpotlightBackdropCardWidget`, `MediaSpotlightSkeletonCardWidget`, `ClassicPosterRailCarouselWidget`, `SpotlightBackdropCarouselWidget`.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: None (pure Flutter/UI package; strictly decoupled from `openfin_core`, connectors, features, and apps).
- **GPU blur budget**: Maximum `<= 2` active `BackdropFilter` layers simultaneously; zero blur on scrolling list cards; zero blur globally when user `reducedTransparency` or OS `MediaQuery.highContrastOf(context)` is active.
- **Landscape-exclusive split Master-Detail**: Side-by-side `38% / 62%` panes render exclusively in landscape viewports of at least `medium` width (`viewportWidth > viewportHeight && viewportWidth >= 600dp`); phones and portrait tablets use single-pane stacked Master -> Detail navigation.
- **Zero hardcoded strings**: All user-facing labels and tooltips are provided by localized callers.

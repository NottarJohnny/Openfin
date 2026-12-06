# Openfin — Glass Design System, Master-Detail & Localization Rules

All visual components live in `packages/openfin_design_system`. Feature packages assemble UI using design-system primitives and **never invent ad-hoc styling**.

---

## 1. Glassmorphism Design Tokens & Styling Variables (Avoid Hardcoded Values)

- **Maximize centralized variables/tokens across all styling layers**:
  - In **Flutter (`openfin_design_system`)**: every reusable visual value MUST live in centralized tokens exposed via `OpenfinTheme` / `ThemeExtension` (colors, glass tints, opacities, blur sigmas, 1px luminous border colors/widths, inner highlights, elevation shadows, spacing scale `OpenfinSpacing`, corner radii `OpenfinRadius`, typography `OpenfinTypography`, animation durations/curves, breakpoints, and `GlassSurfaceLevel.subtle | regular | elevated | dock`).
  - In **CSS (Web shell / HTML / stylesheet layers)**: store the maximum number of values in centralized CSS custom properties (`:root { --openfin-color-...; --openfin-blur-...; --openfin-spacing-...; --openfin-radius-...; --openfin-duration-...; }`) aligned with the design system tokens.
- **Strictly avoid hardcoded values outside the design system**:
  - Do **not** scatter raw `Color(0x...)`, raw opacity literals, arbitrary `BorderRadius`, custom `ImageFilter.blur(...)`, raw `TextStyle`, or raw CSS hex/pixel values inside `packages/features/*` or component stylesheets.
- **Pragmatic single-occurrence exception**:
  - A hardcoded visual value outside the design system is ONLY permitted when it is genuinely specific to a **single, unique occurrence** that has no reusable semantic meaning elsewhere (e.g., an optical tweak for one specific icon or poster aspect ratio).
  - Even in that narrow case, extract it into a **clearly named local constant** (e.g., `static const double _heroPosterOpticalOffset = 6.0;` or a scoped CSS variable) with a short comment explaining why it is not a shared token — never leave unexplained inline magic numbers in widget `build()` methods or CSS rules.
- **Dynamic Ambient Backdrop**:
  - Screens display a subtle, GPU-friendly ambient background tinted from the active media's poster/backdrop palette so translucent glass layers naturally reflect the content.

---

## 2. Performance & Accessibility Budget for Glass UI

`BackdropFilter` is GPU-expensive when abused on mobile and TV hardware. Every contributor MUST respect this budget:

1. **Blur Layer Limit**: Never stack more than **2 active `BackdropFilter` layers** simultaneously in the same visual region (e.g., ambient backdrop → main glass panel → floating dock).
2. **Scrolling Lists & Grids**: Do **not** place individual `BackdropFilter` widgets inside every scrolling poster card. Use lightweight translucent tinted surfaces with crisp glass borders for scrolling items; reserve real blur for persistent chrome (Floating Dock, Master-Detail sheet/overlay, modal dialogs, player HUD).
3. **Reduced Transparency Mode**: `GlassSurfaceWidget` MUST respect a global **"Reduce Transparency"** accessibility/performance setting (exposed in Settings and respecting OS accessibility preferences), falling back gracefully to high-contrast frosted opaque surfaces without blur.
4. **Contrast & Readability**:
   - Text over posters or backdrops MUST always sit above a calibrated scrim/gradient overlay so contrast stays comfortable and legible (WCAG AA target for body/labels).

---

## 3. Adaptive Master-Detail & Floating Glass Dock

### 3.1 Floating Bottom Glass Dock
- Driven **100% dynamically** from active `ModuleRegistry` destinations (`Catalogue`, `Movies`, `Series`, `Settings` by default).
- Floats above content with safe-area padding, translucent glass pill styling, crisp luminous border, smooth active-indicator transition, and haptic feedback on mobile.
- Scrollable content beneath the dock MUST apply bottom inset padding provided by the shell so the last items are never occluded.

### 3.2 Adaptive Master-Detail (`AdaptiveMasterDetailScaffold`)
All content pages (`Catalogue`, `Movies`, `Series`, `Settings`) use a single unified layout component from `openfin_design_system` driven by centralized breakpoints and orientation (`OpenfinBreakpoint.isSplitLayoutForViewport`):
- **Single-Pane Stacked Layout (`compact` `< 600dp` OR any portrait viewport `width <= height`, including portrait tablets)**:
  - Displays the Master view full-screen; selecting an item transitions smoothly to the Detail view (full screen Glass pane with back navigation), preserving Master scroll position.
- **Side-by-Side Split Layout (exclusive to landscape viewports `width >= 600dp` AND `width > height`)**:
  - **`medium` landscape (`600dp – 1024dp`, `width > height` — Foldables / Tablets / Landscape phones)**: Split Master-Detail layout (`38% / 62%`) with two floating Glass panes side by side.
  - **`expanded` landscape (`>= 1024dp`, `width > height` — Large Tablets / Desktop / TV)**: Generous split Master-Detail layout (`38% / 62%`) with persistent backdrop ambiance and rich metadata/episodes panel on the Detail side.
- Feature code MUST NOT invent custom `MediaQuery.of(context).size.width > ...` checks; always read breakpoints and split-layout eligibility from `OpenfinBreakpoint` / `context.isOpenfinSplitLayout`.

---

## 4. Mandatory Localization (`l10n` — English + French)

- **Zero hardcoded user-facing strings** anywhere in `packages/features/*`, `packages/openfin_design_system`, or `apps/*`.
- **Supported locales from day one**: English (`en`, template locale) and French (`fr`).
- Every PR adding or modifying UI text MUST update **both** `en` and `fr` ARB/translation files in the same commit.
- Translation keys MUST be descriptive and namespaced by module (e.g., `moviesEmptyServerNotConfiguredTitle`, `settingsFeatureFlagsSectionHeader`).

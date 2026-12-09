# Openfin — Glass Design System, Master-Detail & Localization Rules

All shared visual components live in `packages/openfin_design_system`. Feature packages assemble UI using design-system primitives, extract every reusable visual element into a dedicated `Widget` component, and **never invent ad-hoc styling**.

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

## 2. Reusable UI Components & Extraction Rule (Mandatory)

Every reusable graphical element in Openfin MUST be implemented as an **independent, self-contained `Widget` component** in its own dedicated file (strictly obeying **One Class Per File**).

### 2.1 Mandatory Extraction Triggers
You **MUST** extract a UI element into a distinct `Widget` class as soon as **either** condition is true:
1. **Non-Unique Vocation (Extract Immediately — Even on 1st Occurrence)**:
   - Any component whose visual or functional role is not inherently unique to a single place in the application (e.g., titled section cards, badges/pills, status or error banners, styled buttons/chips, media poster or backdrop cards, settings control rows, empty/offline recovery panels) MUST be built immediately as a standalone, parameterized `Widget` component rather than inlined inside a page or parent widget.
2. **Rule of Three (`>= 3` Occurrences)**:
   - Any graphical composition, layout structure, or styled element repeated **3 or more times** (`>= 3`, starting at the **3rd occurrence**) within a widget, across a feature, or across the application MUST be extracted into a distinct reusable `Widget` component.

### 2.2 Strict Component Placement (Respecting Package Boundaries)
- **Domain-Agnostic & Cross-Feature Components → `packages/openfin_design_system`**:
  - Any visual component that is independent of a single feature's business models—or intended to be reused across multiple features or app shells—MUST live in `packages/openfin_design_system` and be exported through `package:openfin_design_system/openfin_design_system.dart`.
- **Single-Feature Domain Components → `packages/features/feature_<name>/lib/src/presentation/widgets/`**:
  - Reusable components bound exclusively to a single feature's domain entities live in dedicated files under that feature's `presentation/widgets/` directory.
  - Because `feature_*` → `feature_*` imports are strictly forbidden, as soon as a second feature needs the same visual pattern, generalize its API (primitives, slots, and callbacks instead of feature-specific domain types) and promote it to `packages/openfin_design_system`.

### 2.3 Dedicated `Widget` Classes Only (No Widget Helper Methods)
- **Never** factor reusable or repeated UI into private helper methods or functions returning a `Widget` (e.g., `Widget _buildStatusBadge(...)` or `Widget _buildSectionCard(...)` is forbidden).
- Always extract a dedicated `StatelessWidget`, `StatefulWidget`, or `ConsumerWidget` class (with a `const` constructor whenever possible) in its own `snake_case.dart` file so Flutter can short-circuit element rebuilds, Widget Inspector trees stay readable, and components can be widget-tested in isolation.

---

## 3. Performance & Accessibility Budget for Glass UI

`BackdropFilter` is GPU-expensive when abused on mobile and TV hardware. Every contributor MUST respect this budget:

1. **Blur Layer Limit**: Never stack more than **2 active `BackdropFilter` layers** simultaneously in the same visual region (e.g., ambient backdrop → main glass panel → floating dock).
2. **Scrolling Lists & Grids**: Do **not** place individual `BackdropFilter` widgets inside every scrolling poster card. Use lightweight translucent tinted surfaces with crisp glass borders for scrolling items; reserve real blur for persistent chrome (Floating Dock, Master-Detail sheet/overlay, modal dialogs, player HUD).
3. **Reduced Transparency Mode**: `GlassSurfaceWidget` MUST respect a global **"Reduce Transparency"** accessibility/performance setting (exposed in Settings and respecting OS accessibility preferences), falling back gracefully to high-contrast frosted opaque surfaces without blur.
4. **Contrast & Readability**:
   - Text over posters or backdrops MUST always sit above a calibrated scrim/gradient overlay so contrast stays comfortable and legible (WCAG AA target for body/labels).

---

## 4. Adaptive Master-Detail, Single-Pane Glass Shell & Floating Glass Dock

### 4.1 Floating Bottom Glass Dock & Full-Bleed Underlay Invariant
- Driven **100% dynamically** from active `ModuleRegistry` destinations (`Catalogue`, `Movies`, `Series`, `Settings` by default).
- Floats above content with safe-area padding, translucent glass pill styling, crisp luminous border, smooth active-indicator transition, and haptic feedback on mobile.
- **Mandatory Safe-Area Glass Underlay + Internal Dock-Inset Clearance**:
  - Every top-level destination page — whether split-capable (`AdaptiveMasterDetailScaffold`, `AdaptiveExpandableDetailScaffold`) or single-pane (`GlassSinglePaneScaffold`) — **MUST** extend its outer `GlassSurfaceWidget` (`Layer 1` of the GPU blur budget) beneath `FloatingGlassDockWidget` down to the bottom `SafeArea` with `OpenfinSpacing.small` outer bottom margin (matching `FloatingGlassDockWidget`'s safe-area bottom margin across portrait and landscape).
  - Never terminate or pad the outer `GlassSurfaceWidget` above `FloatingGlassDockWidget` (no premature horizontal cutoff above the dock).
  - Always apply `context.openfinDockBottomInset` (published by `GlassDockInsetScope`) strictly inside inner scrollable padding or centered content clearance (handled automatically by `GlassSinglePaneScaffold(centerContent: true)`) so scrolling content glides visibly behind the translucent blurred dock while the last item and all action buttons remain fully readable and tappable above the dock (including under Reduced Transparency mode).

### 4.2 Adaptive Master-Detail (`AdaptiveMasterDetailScaffold`) & Single-Pane Shell (`GlassSinglePaneScaffold`)
All content pages (`Catalogue`, `Movies`, `Series`, `Settings`) use unified layout shells from `openfin_design_system` driven by centralized breakpoints and orientation (`OpenfinBreakpoint.isSplitLayoutForViewport`):
- **`AdaptiveMasterDetailScaffold`** (for Master-Detail destinations such as `Settings`, `Movies`, `Series`, `Catalogue` browsing):
  - **Single-Pane Stacked Layout (`compact` `< 600dp` OR any portrait viewport `width <= height`, including portrait tablets)**: Displays the Master view full-screen; selecting an item transitions smoothly to the Detail view (full-screen Glass pane with back navigation), preserving Master scroll position.
  - **Side-by-Side Split Layout (exclusive to landscape viewports `width >= 600dp` AND `width > height`)**:
    - **`medium` landscape (`600dp – 1024dp`, `width > height` — Foldables / Tablets / Landscape phones)**: Split Master-Detail layout (`38% / 62%`) with two floating Glass panes side by side extending full-bleed behind the dock.
    - **`expanded` landscape (`>= 1024dp`, `width > height` — Large Tablets / Desktop / TV)**: Generous split Master-Detail layout (`38% / 62%`) with persistent backdrop ambiance and rich metadata/episodes panel on the Detail side.
- **`GlassSinglePaneScaffold`** (for single-pane top-level pages, unconfigured-server recovery states, and connection status views):
  - Shares `AdaptiveMasterDetailScaffold`'s exact responsive outer geometry and full-bleed `SafeArea(bottom: false)` dock underlay across compact/portrait and landscape `medium`/`expanded` viewports, with optional `centerContent: true` for dock-aware centered scrollable states.
- Feature code MUST NOT invent custom `MediaQuery.of(context).size.width > ...` checks; always read breakpoints and split-layout eligibility from `OpenfinBreakpoint` / `context.isOpenfinSplitLayout`.

---

## 5. Mandatory Localization (`l10n` — English + French)

- **Zero hardcoded user-facing strings** anywhere in `packages/features/*`, `packages/openfin_design_system`, or `apps/*`.
- **Supported locales from day one**: English (`en`, template locale) and French (`fr`).
- Every PR adding or modifying UI text MUST update **both** `en` and `fr` ARB/translation files in the same commit.
- Translation keys MUST be descriptive and namespaced by module (e.g., `moviesEmptyServerNotConfiguredTitle`, `settingsFeatureFlagsSectionHeader`).

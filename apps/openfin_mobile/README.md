# `openfin_mobile`

Mobile Flutter composition shell (Android & iOS) hosting Openfin's interactive **Dark Cinema + Liquid Glass** showcase powered by `openfin_design_system` and `openfin_core`.

## Responsibility
- Composes `OpenfinMobileApp`, Riverpod providers, EN + FR localization (`OpenfinMobileLocalizations`), and dynamic Light Pearlescent / Dark Cinema theme wiring via `OpenfinMobileThemeMapper` and `OpenfinThemeBuilder`.
- Hosts `OpenfinShowcaseShellPage` with a live 4-tab **Floating Glass Dock** (`Catalogue`, `Movies`, `Series`, `Settings`) and unified **Adaptive Master-Detail** layouts (`compact`, `medium`, `expanded`) backed by offline curated showcase data.
- Exposes live Theme Mode (`System` / `Light` / `Dark`), 3-Role Accent Palette (5 curated presets + individual swatch pickers + reset), **Reduced Transparency** toggle with OS high-contrast awareness, an interactive Glass surface tier gallery, and local `openfin_core` diagnostics.

## Retired Temporary Bootstrap Files
- Temporary mobile-only styling files (`OpenfinMobileBreakpoints`, `OpenfinMobileSpacing`, `OpenfinMobileRadius`, `OpenfinMobileThemeBuilder`) and the Hello World `BootstrapHomePage` have been retired in favor of centralized primitives in `packages/openfin_design_system`.

## Allowed Dependencies & Invariants
- **Composition root only**: imports `package:openfin_core/openfin_core.dart` and `package:openfin_design_system/openfin_design_system.dart` via public barrels only (zero `/src/` cross-package imports).
- **Zero hardcoded user-facing strings**: 100% EN (`app_en.arb`) and FR (`app_fr.arb`) localization coverage with automatic English fallback.

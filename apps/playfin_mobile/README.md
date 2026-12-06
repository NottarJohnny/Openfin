# `playfin_mobile`

Thin Android and iOS Flutter composition shell for Playfin.

## Responsibility
- Wires `playfin_core` services into Riverpod providers and hosts the root `MaterialApp` with reactive Light/Dark Material 3 theming and EN + FR localization (`PlayfinMobileLocalizations`) with automatic English fallback.
- Renders the temporary Phase 1 bootstrap Hello World screen allowing live verification of **System / Light / Dark** theme mode switching and the **3-role configurable accent palette** (**Primary**, **Secondary**, **Tertiary**) with WCAG AA contrast preservation.

## Supported Platforms
- Android (`apps/playfin_mobile/android`)
- iOS (`apps/playfin_mobile/ios`)

## Architecture & Invariants
- **Composition Root**: Business rules and color validation remain strictly inside `playfin_core`; `playfin_mobile` only translates core preferences into Flutter `ThemeData` and declarative UI widgets.
- **Temporary Bootstrap Shell**: Once `playfin_design_system` and `ModuleRegistry` are introduced in the next Phase 1 issue, centralized mobile theme tokens will migrate into `playfin_design_system` and `BootstrapHomePage` will be replaced by registered dock modules (`Catalogue`, `Movies`, `Series`, `Settings`).
- **Localization**: Zero hardcoded user-facing strings; every key exists in both `lib/src/l10n/app_en.arb` and `lib/src/l10n/app_fr.arb`.

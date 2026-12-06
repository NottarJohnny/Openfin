# `playfin_mobile`

Thin Android and iOS Flutter composition shell for Playfin.

## Responsibility
- Wires `playfin_core` services into Riverpod providers and hosts the root `MaterialApp` with reactive Light/Dark Material 3 theming and EN + FR localization (`PlayfinMobileLocalizations`) with automatic English fallback.
- Renders the temporary Phase 1 bootstrap Hello World screen allowing live verification of **System / Light / Dark** theme mode switching and the **3-role configurable accent palette** (**Primary**, **Secondary**, **Tertiary**) with WCAG AA contrast preservation.

## Supported Platforms
- Android (`apps/playfin_mobile/android`)
- iOS (`apps/playfin_mobile/ios`)

## Branding & Launcher Icons
- Platform-specific mobile icon: `assets/icons/playfin_icon.png` (sourced from root `assets/branding/playfin_icon_mobile.png`, also displayed in-app on the bootstrap greeting card).
- Launcher icons for Android (including adaptive icon with `#240406` background) and iOS (alpha-flattened with `#240406`) are configured in `pubspec.yaml` under `flutter_launcher_icons:` and regenerated via the global CLI (keeping the Melos 8 workspace dependency graph free of `cli_util` conflicts):
  ```bash
  dart pub global activate flutter_launcher_icons
  dart pub global run flutter_launcher_icons
  ```
- After regenerating icons, verify `git diff ios/Runner.xcodeproj/project.pbxproj` to ensure `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` remains `YES`.

## Architecture & Invariants
- **Composition Root**: Business rules and color validation remain strictly inside `playfin_core`; `playfin_mobile` only translates core preferences into Flutter `ThemeData` and declarative UI widgets.
- **Temporary Bootstrap Shell**: Once `playfin_design_system` and `ModuleRegistry` are introduced in the next Phase 1 issue, centralized mobile theme tokens will migrate into `playfin_design_system` and `BootstrapHomePage` will be replaced by registered dock modules (`Catalogue`, `Movies`, `Series`, `Settings`).
- **Localization**: Zero hardcoded user-facing strings; every key exists in both `lib/src/l10n/app_en.arb` and `lib/src/l10n/app_fr.arb`.

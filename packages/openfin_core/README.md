# `openfin_core`

Pure-Dart foundational contract and domain layer shared across all Openfin packages and application shells.

## Responsibility
- Defines standardized Request (`BaseRequest`, `PaginatedRequest`) and Result (`BaseResult`, `ActionResult`, `ObjectResult<T>`, `CollectionResult<T>`, `OpenfinError`) contracts used across all core services, connectors, and feature use cases.
- Provides pure-Dart domain models and services for bootstrap greeting resolution (`BootstrapGreetingService`) and live appearance preferences (`ThemePreferencesService`) supporting System/Light/Dark modes, a 3-role opaque ARGB accent palette (**Primary**, **Secondary**, **Tertiary**), and the global **Reduced Transparency** accessibility preference (`reducedTransparency`).

## Public API Surface
Exported exclusively through `package:openfin_core/openfin_core.dart`:
- **Results**: `BaseResult`, `ActionResult`, `ObjectResult<T>`, `CollectionResult<T>`, `ResultStatus`, `ResultActionType`, `OpenfinError`.
- **Requests**: `BaseRequest`, `PaginatedRequest`, `SortOrder`, `GetBootstrapGreetingRequest`, `GetThemePreferencesRequest`, `UpdateReducedTransparencyRequest`, `UpdateThemePreferencesRequest`, `ResetThemePreferencesRequest`.
- **Constants**: `OpenfinErrorCodes`, `OpenfinErrorLocalizationKeys`.
- **Models & Validation**: `BootstrapGreeting`, `OpenfinThemeMode`, `OpenfinAccentRole`, `OpenfinColorValidator`, `OpenfinAccentPalette`, `OpenfinAccentPalettePreset`, `OpenfinAccentPalettePresets`, `OpenfinThemePreferences`.
- **Services**: `BootstrapGreetingService`, `LocalBootstrapGreetingService`, `ThemePreferencesService`, `InMemoryThemePreferencesService`.

## Modules & Feature Flags
- None registered directly by `openfin_core` in Issue #1 (module and feature-flag contracts will be introduced in subsequent Phase 1 issues).

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: None.
- **Pure-Dart invariant**: Strictly zero Flutter SDK (`package:flutter/...`) or `dart:ui` imports; verified automatically by `melos run verify:boundaries`.

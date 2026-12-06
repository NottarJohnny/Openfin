# `playfin_core`

Pure-Dart foundational contract and domain layer shared across all Playfin packages and application shells.

## Responsibility
- Defines standardized Request (`BaseRequest`, `PaginatedRequest`) and Result (`BaseResult`, `ActionResult`, `ObjectResult<T>`, `CollectionResult<T>`, `PlayfinError`) contracts used across all core services, connectors, and feature use cases.
- Provides pure-Dart domain models and services for bootstrap greeting resolution (`BootstrapGreetingService`) and live appearance preferences (`ThemePreferencesService`) supporting System/Light/Dark modes and a 3-role opaque ARGB accent palette (**Primary**, **Secondary**, **Tertiary**).

## Public API Surface
Exported exclusively through `package:playfin_core/playfin_core.dart`:
- **Results**: `BaseResult`, `ActionResult`, `ObjectResult<T>`, `CollectionResult<T>`, `ResultStatus`, `ResultActionType`, `PlayfinError`.
- **Requests**: `BaseRequest`, `PaginatedRequest`, `SortOrder`, `GetBootstrapGreetingRequest`, `GetThemePreferencesRequest`, `UpdateThemePreferencesRequest`, `ResetThemePreferencesRequest`.
- **Constants**: `PlayfinErrorCodes`, `PlayfinErrorLocalizationKeys`.
- **Models & Validation**: `BootstrapGreeting`, `PlayfinThemeMode`, `PlayfinAccentRole`, `PlayfinColorValidator`, `PlayfinAccentPalette`, `PlayfinAccentPalettePreset`, `PlayfinAccentPalettePresets`, `PlayfinThemePreferences`.
- **Services**: `BootstrapGreetingService`, `LocalBootstrapGreetingService`, `ThemePreferencesService`, `InMemoryThemePreferencesService`.

## Modules & Feature Flags
- None registered directly by `playfin_core` in Issue #1 (module and feature-flag contracts will be introduced in subsequent Phase 1 issues).

## Allowed Dependencies & Invariants
- **Allowed internal Playfin dependencies**: None.
- **Pure-Dart invariant**: Strictly zero Flutter SDK (`package:flutter/...`) or `dart:ui` imports; verified automatically by `melos run verify:boundaries`.

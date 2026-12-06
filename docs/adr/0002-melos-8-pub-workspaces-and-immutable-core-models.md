# ADR-0002: Melos 8 Pub Workspaces, Pure-Dart ARGB Color Contracts, and Immutable Core Models

- **Status:** Accepted
- **Date:** 2026-12-06

---

## Context

Issue #1 bootstraps the Playfin monorepo with its first two packages:
- `packages/playfin_core` (the foundational pure-Dart contract and domain layer), and
- `apps/playfin_mobile` (the Android & iOS Flutter composition shell).

Three concrete architectural decisions must be settled upfront so every subsequent Phase 1–5 package builds on stable, idiomatic foundations for Dart 3.14 / Flutter 3.50 / Melos 8.10:

1. **Workspace Orchestration Format**: Melos 8 deprecated standalone `melos.yaml` in favor of native Dart Pub Workspaces declared directly in the root `pubspec.yaml` (`workspace:` + `melos:`).
2. **Theme Accent Representation in `playfin_core`**: Playfin supports a 3-role configurable accent palette (**Primary**, **Secondary**, **Tertiary**) from day one. `playfin_core` must express theme preferences and validate accent colors while remaining **100% pure Dart** (zero `flutter` or `dart:ui` imports) so domain logic stays framework-agnostic and testable with `dart test`.
3. **Immutability & Code Generation Strategy for Core Contracts**: `BaseRequest` → `PaginatedRequest` → concrete requests and `BaseResult` → `ActionResult` / `ObjectResult<T>` / `CollectionResult<T>` rely heavily on clean Dart class inheritance and generic factory constructors, whereas `freezed` primarily targets value unions and JSON DTOs.

---

## Decision

1. **Adopt Melos 8 Native Pub Workspaces in Root `pubspec.yaml`**:
   - Declare `workspace:` members and `melos:` scripts directly inside the repository root `pubspec.yaml` instead of creating a legacy `melos.yaml` file.
   - Each member package declares `resolution: workspace` in its `pubspec.yaml`, sharing one unified dependency resolution graph and root `pubspec.lock`.
   - Enforce architectural boundaries via a dedicated CLI script (`tool/verify_dependency_boundaries.dart`) invoked through `melos run verify:boundaries`.

2. **Represent Accent Colors as Validated 32-bit Opaque ARGB `int` Values in `playfin_core`**:
   - Store `primaryColorValue`, `secondaryColorValue`, and `tertiaryColorValue` inside `PlayfinAccentPalette` as opaque 32-bit unsigned ARGB integers (`0xFF000000`..`0xFFFFFFFF`), validated by `PlayfinColorValidator`.
   - Defer conversion into Flutter `Color` and WCAG AA `ColorScheme` / `ThemeData` exclusively to Flutter UI packages (`apps/playfin_mobile` in Issue #1, migrating into `packages/playfin_design_system` in the next Phase 1 issue).

3. **Use Pure Immutable `final` Dart Classes for Core Contracts in Issue #1**:
   - Model `BaseRequest`, `BaseResult`, and initial `playfin_core` entities as `@immutable` pure-Dart `final` classes with `const` constructors, explicit `copyWith` methods, value equality (`==` / `hashCode`), and `List.unmodifiable` collection views.
   - Defer introducing `freezed`, `json_serializable`, and `build_runner` until Phase 2 when HTTP connectors (`playfin_connector_jellyfin`, `playfin_connector_seerr`) require JSON serialization and union DTOs.

---

## Consequences

### Positive
- Zero deprecation warnings on Melos 8.10+ and instant shared dependency resolution via native Dart Pub Workspaces.
- `packages/playfin_core` stays 100% pure Dart with fast `dart test` execution and zero Flutter SDK coupling.
- Clean Dart class inheritance across `BaseRequest` / `PaginatedRequest` and `BaseResult` / `ActionResult` / `ObjectResult<T>` / `CollectionResult<T>` without fighting codegen limitations.
- Automated enforcement of package dependency boundaries and `/src/` import bans from the very first commit.

### Trade-offs & Mitigations
- **Manual `copyWith` / `==` / `hashCode` in `playfin_core` models**: Acceptable for the small, stable core contract surface; Phase 2 JSON DTOs and complex feature states will adopt `freezed` + `build_runner` where boilerplate reduction pays off.
- **Mapping ARGB `int` to Flutter `Color` in UI layers**: Minimal one-line conversion (`Color(argbValue)`) isolated inside `PlayfinMobileThemeBuilder` (and later `playfin_design_system`), preserving strict layer boundaries.

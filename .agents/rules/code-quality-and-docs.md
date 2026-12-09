# Openfin — Code Quality, Structure & Documentation Rules

These rules are designed so that every file in Openfin is immediately understandable, safe to modify, and uniformly structured for **both humans and AI agents**.

---

## 1. One Class Per File (Strict Rule)

- **Every class, mixin, enum, or extension MUST live in its own dedicated file.**
- The file name MUST match the exact class name in `snake_case` (e.g., `class FloatingGlassDockWidget` → `floating_glass_dock_widget.dart`, `class FetchMoviesUseCase` → `fetch_movies_use_case.dart`).
- **Narrow, explicitly allowed exceptions**:
  1. Code-generated sibling files (`*.g.dart`, `*.freezed.dart`) linked via `part`.
  2. Flutter `StatefulWidget` + its private `State<T>` pair (`_FooWidgetState`) in the same file.
  3. Very small `sealed class` union hierarchies where all direct subtypes are concise value holders (< 15 lines each) and total file length remains well under 150 lines; otherwise split each subtype into its own file using `part` or separate files.
- Never bundle multiple unrelated widgets, models, or exceptions into a single file.

---

## 2. Responsibility-Driven Naming

Every identifier (package, file, class, method, variable) MUST explicitly reveal **its responsibility and architectural role**:

- **Good class names**:
  - `FetchJellyfinMoviesUseCase`
  - `JellyfinMovieMapper`
  - `SeerrCatalogRepositoryImpl`
  - `FeatureFlagRegistryNotifier`
  - `FloatingGlassDockWidget`
  - `MediaDetailActionsSlot`
  - `GetMoviesRequest`
  - `CollectionResult<T>`
- **Forbidden vague names**:
  - Never create `Utils`, `Helpers`, `Common`, `Misc`, `Manager`, `Handler`, `Processor`, or `Data` classes/files without a concrete domain responsibility.
- **Methods & functions**:
  - Start with a clear action verb (`fetch...`, `resolve...`, `register...`, `toggle...`, `mapDtoToEntity...`, `buildAdaptiveLayout...`).
  - Boolean properties and methods start with `is`, `has`, `can`, `should` (e.g., `isFeatureEnabled`, `hasActiveJellyfinSession`).
- **Variables, parameters & fields (No Cryptic Abbreviations)**:
  - Variable names MUST be explicit, readable, and never overly abbreviated.
  - **Good**: `selectedMovie`, `jellyfinServerConfiguration`, `movieCollectionResult`, `activeFeatureFlags`, `glassSurfacePadding`.
  - **Forbidden**: cryptic shorthand such as `usr`, `cfg`, `res`, `req`, `btn`, `val`, `tmp`, `idx`, `arr`, `obj`, `err`, or single-letter names (`x`, `e`, `m`, `s`) outside trivial, self-evident short loop/lambda expressions.
  - Only universally standard domain acronyms (`id`, `url`, `api`, `http`, `dto`, `tmdbId`, `imdbId`, `l10n`) are acceptable, and even then prefer contextual names (`movieId`, `jellyfinBaseUrl`, `seerrApiKey`).

---

## 3. Omnipresent Documentation (Mandatory)

Openfin prioritizes clarity over terseness. Documentation is a first-class deliverable, not an afterthought.

### 3.1 Package-Level `README.md`
Every package under `packages/` and `apps/` MUST contain a concise `README.md` (10–25 lines) stating:
1. Package responsibility.
2. Public API surface (exported from `lib/<package>.dart`).
3. Registered modules and feature flags (if any).
4. Allowed dependencies and key architectural invariants.

### 3.2 Dartdoc (`///`) Everywhere on Public APIs
Every public symbol MUST have clear Dartdoc comments (`///`):
- Every class, abstract interface, mixin, enum, and enum value (when non-obvious).
- Every public method, getter, constructor (non-trivial), and Riverpod provider.
- Document parameters, return semantics (`ObjectResult` / `CollectionResult` failure conditions), and side effects.

### 3.3 Detailed Inline Comments on Complex Logic
Whenever code implements non-trivial logic, you **MUST** write detailed explanatory comments covering:
- **WHY** the approach was chosen (invariants, constraints, trade-offs).
- **Step-by-step data/state flow** for multi-step algorithms (e.g., Jellyfin ↔ Seerr TMDB/IMDB cross-matching, token refresh & retry, hot feature-flag route recalculation, playback progress sync, adaptive Master-Detail state preservation, `BackdropFilter` optimization).
- **Edge cases** explicitly handled (offline server, empty dock fallback, concurrent toggle, race conditions).
- Avoid trivial restatements of syntax (do not write `// Increment counter` above `counter++`).

---

## 4. File Size, Widget Decomposition & Reusable UI Components

- **Target file size**: keep files concise, ideally **under 250–300 lines**.
- **Target `build()` method size**: decompose a widget into dedicated child widget classes (each in its own file!) as soon as `build()` approaches **~80–100 lines** or mixes layout and presentation concerns.
- **Mandatory reusable component extraction (Strict Rule — see `design-system-glass.md` §2)**:
  - Extract any UI element into a standalone `Widget` class in its own file as soon as it **is not inherently unique** in the application (even on its 1st occurrence) **OR** is repeated **3 or more times (`>= 3`, starting at the 3rd occurrence)**.
  - Place domain-agnostic / cross-feature visual components in `packages/openfin_design_system`, and single-feature domain widgets in `packages/features/feature_<name>/lib/src/presentation/widgets/`.
  - **No `Widget _buildXxx(...)` helper methods**: never use private methods or functions returning `Widget` as a substitute for a dedicated `Widget` class (`const` constructor preferred).
- **Thematic Subfolder Organization (Soft Recommendation)**: When a layer directory grows past ~8–10 files with diverging themes, group files layer-first, theme-second (mirrored in `test/`, with public barrel exports unchanged) — see `architecture.md` §3.
- Code Review will reject (`CHANGES_REQUESTED`) unextracted non-unique components, repeated UI structures (`>= 3`), widget-returning helper methods, and oversized files/widgets.

---

## 5. Strict Dart, Riverpod & Freezed Standards

- **Strict analyzer settings**: `strict-casts: true`, `strict-inference: true`, `strict-raw-types: true`. Zero warnings tolerated (`dart analyze` must be spotless).
- **No `dynamic`**: strictly forbidden across domain, presentation, and module layers. Permitted only inside isolated JSON decoding boundaries inside `data/` mappers with immediate validation.
- **Immutability by default**:
  - Use `final` fields everywhere; use **Freezed** for domain entities, requests, and complex UI state models.
  - Return unmodifiable views (`List.unmodifiable(...)`) or immutable collections from services and registries.
- **State Management**:
  - Use **Riverpod** exclusively across the entire monorepo (no Provider, BLoC, GetX, or ad-hoc singletons).
  - Keep widgets pure and declarative; move async orchestration and side effects into Riverpod notifiers/use cases.
- **No silent errors**:
  - Never write empty `catch (_) {}` blocks. Convert low-level exceptions (Dio, parsing, storage) into structured `OpenfinError` instances wrapped in `BaseResult` subclasses (`ObjectResult.failure`, `CollectionResult.failure`, `ActionResult.failure`).
- **No magic strings or numbers**:
  - Feature flag IDs, route paths, UI slot keys, storage keys, and animation/spacing constants MUST be declared as typed constants or enums.

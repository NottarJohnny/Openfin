# Openfin — Product Vision

Openfin is a unified, client-direct **Jellyfin + Seerr** media client designed to bring media discovery, requesting, library browsing, and high-quality playback together inside one cohesive, modern **Glassmorphism** application.

---

## 1. Core Experience

### Three Primary Destinations (Floating Bottom Glass Dock)
Navigation is anchored by a floating, translucent glass dock at the bottom of the screen, dynamically populated from active modules:

1. **Catalogue** *(Seerr Integration)*:
   - Discover trending, popular, and upcoming movies and series.
   - Search the global catalog, inspect details, submit requests, and view request statuses.
   - Cross-reference with Jellyfin (via TMDB/IMDB IDs) so items already available on Jellyfin can be launched directly.
2. **Library** *(Jellyfin Integration — Movies & Series)*:
   - Browse the user's personal Jellyfin movie and TV series libraries behind a unified Catalogue-style Top Control Bar (`Movies` / `Series` tabs), shared debounced search, dynamic sub-library scoping, and native Jellyfin sorting & filtering.
   - Rich Adaptive Master-Detail view (`UiSlotIds.libraryDetail`) with backdrop ambiance, synopsis, cast, seasons/episodes, media specs, and direct playback.
3. **Settings** *(Core Module)*:
   - Configure and test **Jellyfin** (credentials + Quick Connect) and **Seerr** (Jellyfin auth, local account, or API key) connections independently over mandatory **HTTPS (`https://`)** transport.
   - Manage **Modules & Feature Flags live at runtime** (enable/disable pages and individual UI sections without restarting).
   - Configure appearance (Reduced Transparency, language EN/FR) and playback preferences.

---

## 2. Design & UX Principles

- **Modern Glassmorphism**: layered translucent surfaces, crisp 1px luminous borders, ambient color bleed extracted from the active media backdrop, and strict GPU performance discipline (`BackdropFilter` layer budget + Reduced Transparency toggle).
- **Adaptive Master-Detail Navigation**:
  - **Compact (Smartphones portrait)**: Master list/grid with fluid transition to a rich Detail screen/sheet preserving scroll position.
  - **Medium & Expanded (Tablets / Landscape / Desktop / TV)**: Side-by-side split Master-Detail layout with persistent detail richness.
- **Multilingual by Default**: Full English (`en`) and French (`fr`) localization from day one.

---

## 3. Modularity & Extensibility

- **Every UI page and UI section is an independent module** registered through `ModuleRegistry` and controlled by typed `FeatureFlag` definitions.
- Toggling any flag immediately updates the Floating Dock, active UI slots, and router state.
- Modules are physically isolated into separate packages with zero horizontal coupling and wrapped in `ModuleErrorBoundaryWidget` so a single module or offline server never breaks the rest of Openfin.
- This internal plugin contract is designed to support future external plugins without architectural refactoring.

---

## 4. Target Platforms (Incremental Rollout)

1. **Mobile First**: Android & iOS (`apps/openfin_mobile`).
2. **Living Room**: Android TV with D-Pad / 10-foot UI (`apps/openfin_tv`).
3. **Desktop**: Windows, macOS, Linux (`apps/openfin_desktop`).
4. **Web**: Browser client (`apps/openfin_web`).

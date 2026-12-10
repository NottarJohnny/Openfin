import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_movies/feature_movies.dart';
import 'package:feature_series/feature_series.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:openfin_core/openfin_core.dart';

/// Composition-root module catalog assembling all Level-1 modules registered
/// into `openfin_mobile`'s [ModuleRegistry].
///
/// Registers:
/// 1. `Catalogue` (`/catalogue`, Dock #1, requires Seerr)
/// 2. `Movies` (`/movies`, Dock #2, requires Jellyfin)
/// 3. `Series` (`/series`, Dock #3, requires Jellyfin)
/// 4. `Settings` (`/settings`, Dock #4, `isCoreRequired: true`, from
///    `feature_settings`)
abstract final class MobileModuleCatalog {
  /// Canonical Floating Glass Dock display order for Catalogue (1st).
  static const int catalogueDockOrder = 10;

  /// Canonical Floating Glass Dock display order for Movies (2nd).
  static const int moviesDockOrder = 20;

  /// Canonical Floating Glass Dock display order for Series (3rd).
  static const int seriesDockOrder = 30;

  /// Builds the canonical [ModuleRegistry] for `openfin_mobile`.
  static ModuleRegistry buildRegistry() {
    return ModuleRegistry(
      modules: <OpenfinModuleDescriptor>[
        CatalogueModuleManifest.buildDescriptor(),
        MoviesModuleManifest.buildDescriptor(),
        SeriesModuleManifest.buildDescriptor(),
        SettingsModuleManifest.buildDescriptor(),
      ],
    );
  }
}

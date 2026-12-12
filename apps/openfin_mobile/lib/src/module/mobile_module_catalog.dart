import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_library/feature_library.dart';
import 'package:feature_player/feature_player.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:openfin_core/openfin_core.dart';

/// Composition-root module catalog assembling all Level-1 modules registered
/// into `openfin_mobile`'s [ModuleRegistry].
///
/// Registers:
/// 1. `Catalogue` (`/catalogue`, Dock #1, requires Seerr)
/// 2. `Library` (`/library`, Dock #2, requires Jellyfin — Movies & Series)
/// 3. `Settings` (`/settings`, Dock #3, `isCoreRequired: true`, from
///    `feature_settings`)
abstract final class MobileModuleCatalog {
  /// Canonical Floating Glass Dock display order for Catalogue (1st).
  static const int catalogueDockOrder = 10;

  /// Canonical Floating Glass Dock display order for Library (2nd).
  static const int libraryDockOrder = 20;

  /// Builds the canonical [ModuleRegistry] for `openfin_mobile`.
  static ModuleRegistry buildRegistry() {
    return ModuleRegistry(
      modules: <OpenfinModuleDescriptor>[
        CatalogueModuleManifest.buildDescriptor(),
        LibraryModuleManifest.buildDescriptor(),
        PlayerModuleManifest.buildDescriptor(),
        SettingsModuleManifest.buildDescriptor(),
      ],
    );
  }
}

import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_library/feature_library.dart';
import 'package:feature_player/feature_player.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:openfin_core/openfin_core.dart';

/// Composition-root module catalog assembling all Level-1 modules registered
/// into `openfin_tv`'s [ModuleRegistry].
///
/// Registers:
/// 1. `Catalogue` (`/catalogue`, Rail #1, requires Seerr)
/// 2. `Library` (`/library`, Rail #2, requires Jellyfin — Movies & Series)
/// 3. `Player` (`/player`, fullscreen playback, requires Jellyfin)
/// 4. `Settings` (`/settings`, Rail #3, `isCoreRequired: true`)
abstract final class TvModuleCatalog {
  /// Builds the canonical [ModuleRegistry] for `apps/openfin_tv`.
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

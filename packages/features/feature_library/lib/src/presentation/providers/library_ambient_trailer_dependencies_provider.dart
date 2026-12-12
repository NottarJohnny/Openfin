import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

/// Pure-UI video surface builder signature injected by the composition root so
/// `feature_library` never imports `openfin_player` or `media_kit`.
typedef LibraryAmbientVideoSurfaceBuilder =
    Widget Function(BuildContext context, OpenfinPlayerEngine engine);

/// Dependency bundle injected from the composition root (`apps/openfin_mobile`)
/// to power ambient background trailer previews inside Library detail views.
typedef LibraryAmbientTrailerDependencies = ({
  TrailerStreamResolverService streamResolverService,
  OpenfinPlayerEngineFactory playerEngineFactory,
  AmbientTrailerFocusCoordinator? focusCoordinator,
  LibraryAmbientVideoSurfaceBuilder? videoSurfaceBuilder,
});

/// Overridable Riverpod provider supplying ambient trailer playback
/// dependencies for `feature_library`.
final Provider<LibraryAmbientTrailerDependencies>
libraryAmbientTrailerDependenciesProvider =
    Provider<LibraryAmbientTrailerDependencies>(
      (Ref ref) => (
        streamResolverService: const UnconfiguredTrailerStreamResolverService(),
        playerEngineFactory: const UnconfiguredOpenfinPlayerEngineFactory(),
        focusCoordinator: null,
        videoSurfaceBuilder: null,
      ),
    );

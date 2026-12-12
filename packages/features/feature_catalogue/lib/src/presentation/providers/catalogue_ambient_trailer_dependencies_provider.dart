import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

/// Pure-UI video surface builder signature injected by the composition root so
/// `feature_catalogue` never imports `openfin_player` or `media_kit`.
typedef CatalogueAmbientVideoSurfaceBuilder =
    Widget Function(BuildContext context, OpenfinPlayerEngine engine);

/// Dependency bundle injected from the composition root (`apps/openfin_mobile`)
/// to power ambient background trailer previews inside Catalogue detail views.
typedef CatalogueAmbientTrailerDependencies = ({
  TrailerStreamResolverService streamResolverService,
  OpenfinPlayerEngineFactory playerEngineFactory,
  AmbientTrailerFocusCoordinator? focusCoordinator,
  CatalogueAmbientVideoSurfaceBuilder? videoSurfaceBuilder,
});

/// Overridable Riverpod provider supplying ambient trailer playback
/// dependencies for `feature_catalogue`.
final Provider<CatalogueAmbientTrailerDependencies>
catalogueAmbientTrailerDependenciesProvider =
    Provider<CatalogueAmbientTrailerDependencies>(
      (Ref ref) => (
        streamResolverService: const UnconfiguredTrailerStreamResolverService(),
        playerEngineFactory: const UnconfiguredOpenfinPlayerEngineFactory(),
        focusCoordinator: null,
        videoSurfaceBuilder: null,
      ),
    );

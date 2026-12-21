import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Scoped [AmbientTrailerFocusCoordinator] provider for `apps/openfin_tv` so
/// ambient background trailers pause immediately when switching destinations
/// or launching fullscreen video/trailer playback.
final Provider<AmbientTrailerFocusCoordinator>
tvAmbientTrailerFocusCoordinatorProvider =
    Provider<AmbientTrailerFocusCoordinator>((Ref ref) {
      final AmbientTrailerFocusCoordinator coordinator =
          AmbientTrailerFocusCoordinator();
      ref.onDispose(coordinator.dispose);
      return coordinator;
    });

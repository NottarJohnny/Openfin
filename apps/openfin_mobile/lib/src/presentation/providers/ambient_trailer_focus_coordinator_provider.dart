import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Composition-root Riverpod provider owning the shared
/// [AmbientTrailerFocusCoordinator] used to suspend ambient detail trailers on
/// Floating Glass Dock tab switches, `/player` launches, and `/trailer`
/// launches.
final Provider<AmbientTrailerFocusCoordinator>
ambientTrailerFocusCoordinatorProvider =
    Provider<AmbientTrailerFocusCoordinator>((Ref ref) {
      final AmbientTrailerFocusCoordinator coordinator =
          AmbientTrailerFocusCoordinator();
      ref.onDispose(() {
        unawaited(coordinator.dispose());
      });
      return coordinator;
    });

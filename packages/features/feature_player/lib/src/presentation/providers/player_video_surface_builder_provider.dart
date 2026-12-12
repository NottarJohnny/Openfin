import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/player_video_surface_builder.dart';

/// Overridable Riverpod provider supplying the [PlayerVideoSurfaceBuilder]
/// callback that renders the concrete native video surface.
///
/// Defaults to a dark placeholder surface so `feature_player` unit and widget
/// tests run cleanly without loading native `libmpv` FFI bindings. Overridden
/// in `apps/openfin_mobile` with `MediaKitVideoSurfaceWidget`.
final Provider<PlayerVideoSurfaceBuilder> playerVideoSurfaceBuilderProvider =
    Provider<PlayerVideoSurfaceBuilder>(
      (Ref ref) =>
          (
            BuildContext context,
            OpenfinPlayerEngine engine,
            PlayerVideoFitMode videoFit,
            SubtitleAppearancePreferences subtitlePreferences,
          ) => const ColoredBox(color: Colors.black),
    );

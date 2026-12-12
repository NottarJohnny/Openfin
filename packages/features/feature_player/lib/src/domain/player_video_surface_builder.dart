import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

/// Function signature injected by the composition root (`apps/openfin_mobile`)
/// to render the concrete platform video surface widget (for example
/// `MediaKitVideoSurfaceWidget`) without `feature_player` ever importing
/// `openfin_player`.
typedef PlayerVideoSurfaceBuilder =
    Widget Function(
      BuildContext context,
      OpenfinPlayerEngine engine,
      PlayerVideoFitMode videoFit,
      SubtitleAppearancePreferences subtitlePreferences,
    );

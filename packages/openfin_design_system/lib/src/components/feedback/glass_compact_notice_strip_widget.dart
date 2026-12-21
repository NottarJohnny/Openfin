import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Compact, single-strip, zero-blur Glass informational notice banner designed
/// for tight overlays (such as modal pickers and player casting canvases) where
/// a full titled [GlassNoticeBannerWidget] would compete with primary controls.
///
/// Always renders with `GlassSurfaceLevel.subtle` and `enableBlur: false`
/// (`0` added `BackdropFilter` layers) and degrades automatically to a
/// high-contrast opaque surface when Reduced Transparency is enabled.
final class GlassCompactNoticeStripWidget extends StatelessWidget {
  /// Creates a [GlassCompactNoticeStripWidget].
  const GlassCompactNoticeStripWidget({
    required this.message,
    this.tone = GlassStatusTone.info,
    this.icon = Icons.info_outline_rounded,
    super.key,
  });

  /// Localized concise guidance or informational copy.
  final String message;

  /// Semantic status tone controlling the subtle surface tint, 1px border, and
  /// leading icon color.
  final GlassStatusTone tone;

  /// Leading icon reinforcing the notice tone.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;

    final Color toneColor = glassTheme.resolveStatusColor(
      tone: tone,
      colorScheme: colorScheme,
    );

    return GlassSurfaceWidget(
      level: GlassSurfaceLevel.subtle,
      enableBlur: false,
      borderRadius: OpenfinRadius.medium,
      tintColor: toneColor,
      borderColorOverride: toneColor,
      padding: const EdgeInsets.all(OpenfinSpacing.small),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: OpenfinSpacing.extraExtraSmall),
            child: Icon(
              icon,
              size: OpenfinSpacing.compactIconSize,
              color: toneColor,
            ),
          ),
          const SizedBox(width: OpenfinSpacing.small),
          Flexible(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

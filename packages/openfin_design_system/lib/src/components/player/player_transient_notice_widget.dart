import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Reusable compact Liquid Glass notice banner rendered at the top-center of
/// the video player HUD when reporting non-fatal stream switching notices
/// (such as quality/version rollback or automatic reset to Auto).
///
/// Mounted strictly while a transient notice is active and spatially disjoint
/// from bottom HUD controls so Openfin's `<= 2` `BackdropFilter` budget is
/// respected.
final class PlayerTransientNoticeWidget extends StatelessWidget {
  /// Creates a [PlayerTransientNoticeWidget].
  const PlayerTransientNoticeWidget({
    required this.message,
    this.dismissTooltip,
    this.onDismiss,
    super.key,
  });

  /// Maximum banner width (`460dp`) keeping messages legible over widescreen
  /// video frames.
  static const double _maxBannerWidth = 460.0;

  /// Compact dismiss icon button hit size (`32dp`) inside the banner pill.
  static const double _dismissButtonSize = 32.0;

  /// Localized message displayed inside the transient notice banner.
  final String message;

  /// Optional localized accessibility tooltip for the dismiss button.
  final String? dismissTooltip;

  /// Optional callback invoked when the user dismisses the notice.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Semantics(
      liveRegion: true,
      label: message,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxBannerWidth),
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.elevated,
          borderRadius: OpenfinRadius.pill,
          padding: const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.medium,
            vertical: OpenfinSpacing.extraSmall,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                size: OpenfinSpacing.compactIconSize,
                color: colorScheme.primary,
              ),
              const SizedBox(width: OpenfinSpacing.extraSmall),
              Flexible(
                child: Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (onDismiss != null) ...<Widget>[
                const SizedBox(width: OpenfinSpacing.extraSmall),
                SizedBox(
                  width: _dismissButtonSize,
                  height: _dismissButtonSize,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    tooltip: dismissTooltip,
                    onPressed: onDismiss,
                    icon: Icon(
                      Icons.close_rounded,
                      size: OpenfinSpacing.compactIconSize,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

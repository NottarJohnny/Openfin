import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/glass_step_progress_state.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'glass_status_badge_widget.dart';

/// Zero-blur reusable row displaying the live state of a single step inside a
/// multi-step asynchronous workflow (such as WireGuard → Jellyfin → Seerr
/// automated onboarding).
///
/// Pairs a leading semantic icon or inline spinner, a localized step title with
/// optional detail copy, and a trailing [GlassStatusBadgeWidget].
final class GlassStepProgressRowWidget extends StatelessWidget {
  /// Creates a [GlassStepProgressRowWidget].
  const GlassStepProgressRowWidget({
    required this.title,
    required this.statusLabel,
    required this.state,
    this.detail,
    super.key,
  });

  /// Stroke width (`2.2dp`) for the compact leading progress spinner.
  static const double _spinnerStrokeWidth = 2.2;

  /// Localized step heading (for example `WireGuard VPN`).
  final String title;

  /// Localized compact status label displayed inside the trailing badge.
  final String statusLabel;

  /// Semantic execution state controlling icon, accent color, and badge tone.
  final GlassStepProgressState state;

  /// Optional localized detail or error explanation shown beneath [title].
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;

    final GlassStatusTone badgeTone = _resolveStatusTone();
    final Color indicatorColor = badgeTone == GlassStatusTone.neutral
        ? colorScheme.onSurfaceVariant
        : glassTheme.resolveStatusColor(
            tone: badgeTone,
            colorScheme: colorScheme,
          );

    return GlassSurfaceWidget(
      enableBlur: false,
      borderRadius: OpenfinRadius.medium,
      padding: const EdgeInsets.symmetric(
        horizontal: OpenfinSpacing.medium,
        vertical: OpenfinSpacing.small,
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: OpenfinSpacing.standardIconSize,
            height: OpenfinSpacing.standardIconSize,
            child: state == GlassStepProgressState.inProgress
                ? CircularProgressIndicator(
                    strokeWidth: _spinnerStrokeWidth,
                    color: indicatorColor,
                  )
                : Icon(
                    _resolveLeadingIcon(),
                    size: OpenfinSpacing.standardIconSize,
                    color: indicatorColor,
                  ),
          ),
          const SizedBox(width: OpenfinSpacing.small),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                if (detail != null && detail!.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                  Text(
                    detail!,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: OpenfinSpacing.small),
          GlassStatusBadgeWidget(label: statusLabel, tone: badgeTone),
        ],
      ),
    );
  }

  GlassStatusTone _resolveStatusTone() {
    return switch (state) {
      GlassStepProgressState.pending => GlassStatusTone.neutral,
      GlassStepProgressState.inProgress => GlassStatusTone.info,
      GlassStepProgressState.success => GlassStatusTone.positive,
      GlassStepProgressState.warning => GlassStatusTone.warning,
      GlassStepProgressState.error => GlassStatusTone.danger,
      GlassStepProgressState.skipped => GlassStatusTone.warning,
    };
  }

  IconData _resolveLeadingIcon() {
    return switch (state) {
      GlassStepProgressState.pending => Icons.schedule_rounded,
      GlassStepProgressState.inProgress => Icons.sync_rounded,
      GlassStepProgressState.success => Icons.check_circle_rounded,
      GlassStepProgressState.warning => Icons.info_rounded,
      GlassStepProgressState.error => Icons.error_rounded,
      GlassStepProgressState.skipped => Icons.skip_next_rounded,
    };
  }
}

import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_button_variant.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../surfaces/glass_surface_widget.dart';
import 'glass_status_badge_widget.dart';

/// Compact, **zero-blur** Glass contextual status strip pairing a semantic
/// [GlassStatusBadgeWidget], localized [summaryText], and optional trailing
/// one-tap [GlassActionButtonWidget].
///
/// Automatically adapts between a single horizontal row on wide panes and a
/// clean stacked trailing action on narrow compact panes so longer localized
/// copy (such as French labels) never overflows.
final class GlassStatusActionBannerWidget extends StatelessWidget {
  /// Creates a [GlassStatusActionBannerWidget].
  const GlassStatusActionBannerWidget({
    required this.statusLabel,
    required this.summaryText,
    this.tone = GlassStatusTone.info,
    this.icon = Icons.shield_outlined,
    this.actionLabel,
    this.onActionPressed,
    super.key,
  });

  /// Minimum banner width (`460dp`) required to keep the trailing CTA inline
  /// beside the status summary without cramping localized text.
  static const double _inlineActionMinWidth = 460.0;

  /// Short localized status pill label (for example `VPN • Connected`).
  final String statusLabel;

  /// Localized contextual explanation displayed beside or below [statusLabel].
  final String summaryText;

  /// Semantic status tone controlling badge and border accents.
  final GlassStatusTone tone;

  /// Leading icon displayed inside the status badge and banner.
  final IconData icon;

  /// Optional localized label for the trailing action CTA.
  final String? actionLabel;

  /// Optional callback invoked when the trailing action CTA is pressed.
  final VoidCallback? onActionPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;

    final Color toneColor = glassTheme.resolveStatusColor(
      tone: tone,
      colorScheme: colorScheme,
    );
    final bool hasAction =
        actionLabel != null &&
        actionLabel!.trim().isNotEmpty &&
        onActionPressed != null;

    return GlassSurfaceWidget(
      level: GlassSurfaceLevel.subtle,
      enableBlur: false,
      borderRadius: OpenfinRadius.medium,
      tintColor: tone == GlassStatusTone.neutral ? null : toneColor,
      borderColorOverride: tone == GlassStatusTone.neutral ? null : toneColor,
      padding: const EdgeInsets.all(OpenfinSpacing.small),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool useInlineAction =
              hasAction && constraints.maxWidth >= _inlineActionMinWidth;

          final Widget summaryColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassStatusBadgeWidget(
                label: statusLabel,
                tone: tone,
                icon: icon,
              ),
              const SizedBox(height: OpenfinSpacing.extraSmall),
              Text(
                summaryText,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          );

          if (!hasAction) {
            return summaryColumn;
          }

          final Widget actionButton = GlassActionButtonWidget(
            label: actionLabel!,
            variant: GlassButtonVariant.secondary,
            onPressed: onActionPressed,
          );

          if (useInlineAction) {
            return Row(
              children: <Widget>[
                Expanded(child: summaryColumn),
                const SizedBox(width: OpenfinSpacing.small),
                actionButton,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              summaryColumn,
              const SizedBox(height: OpenfinSpacing.small),
              Align(alignment: Alignment.centerRight, child: actionButton),
            ],
          );
        },
      ),
    );
  }
}

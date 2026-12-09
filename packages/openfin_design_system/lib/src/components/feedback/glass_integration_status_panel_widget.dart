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

/// Reusable, **zero-blur** Glass integration status panel displaying an icon
/// medallion, optional status badge, heading, explanatory message, optional
/// metadata rows, and primary/secondary recovery or navigation actions.
final class GlassIntegrationStatusPanelWidget extends StatelessWidget {
  /// Creates a [GlassIntegrationStatusPanelWidget].
  const GlassIntegrationStatusPanelWidget({
    required this.icon,
    required this.title,
    required this.message,
    this.statusTone = GlassStatusTone.neutral,
    this.badgeLabel,
    this.badgeIcon,
    this.metadataRows = const <Widget>[],
    this.isLoading = false,
    this.primaryActionLabel,
    this.primaryActionIcon,
    this.onPrimaryActionPressed,
    this.secondaryActionLabel,
    this.secondaryActionIcon,
    this.onSecondaryActionPressed,
    super.key,
  });

  /// Size of the circular Glass icon medallion above the heading.
  static const double _iconMedallionSize = 56.0;

  /// Size of the glyph rendered inside the medallion.
  static const double _panelIconSize = 28.0;

  /// Maximum panel width so status cards stay visually balanced on tablets and
  /// wide desktop viewports.
  static const double _maxPanelWidth = 480.0;

  /// Compact progress spinner diameter rendered while [isLoading] is `true`.
  static const double _loadingIndicatorSize = 20.0;

  /// Stroke width of the loading spinner.
  static const double _loadingStrokeWidth = 2.2;

  /// Leading icon illustrating the integration status.
  final IconData icon;

  /// Localized heading describing the current integration state.
  final String title;

  /// Localized body copy explaining the state or recovery guidance.
  final String message;

  /// Semantic status tone coloring the medallion and optional status badge.
  final GlassStatusTone statusTone;

  /// Optional localized label displayed inside a [GlassStatusBadgeWidget].
  final String? badgeLabel;

  /// Optional leading icon inside the [GlassStatusBadgeWidget].
  final IconData? badgeIcon;

  /// Optional structured metadata widgets (such as [GlassKeyValueRowWidget]).
  final List<Widget> metadataRows;

  /// Displays a compact progress indicator alongside the badge when `true`.
  final bool isLoading;

  /// Optional localized primary CTA label.
  final String? primaryActionLabel;

  /// Optional leading icon for the primary CTA button.
  final IconData? primaryActionIcon;

  /// Callback invoked when the user taps the primary CTA button.
  final VoidCallback? onPrimaryActionPressed;

  /// Optional localized secondary CTA label.
  final String? secondaryActionLabel;

  /// Optional leading icon for the secondary CTA button.
  final IconData? secondaryActionIcon;

  /// Callback invoked when the user taps the secondary CTA button.
  final VoidCallback? onSecondaryActionPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;

    final Color accentColor = glassTheme.resolveStatusColor(
      tone: statusTone,
      colorScheme: colorScheme,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxPanelWidth),
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          borderRadius: OpenfinRadius.extraLarge,
          padding: const EdgeInsets.all(OpenfinSpacing.extraLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassSurfaceWidget(
                level: GlassSurfaceLevel.subtle,
                enableBlur: false,
                borderRadius: OpenfinRadius.pill,
                tintColor: accentColor,
                child: SizedBox(
                  width: _iconMedallionSize,
                  height: _iconMedallionSize,
                  child: isLoading
                      ? Center(
                          child: SizedBox(
                            width: _loadingIndicatorSize,
                            height: _loadingIndicatorSize,
                            child: CircularProgressIndicator(
                              strokeWidth: _loadingStrokeWidth,
                              color: accentColor,
                            ),
                          ),
                        )
                      : Icon(icon, size: _panelIconSize, color: accentColor),
                ),
              ),
              if (badgeLabel != null) ...<Widget>[
                const SizedBox(height: OpenfinSpacing.small),
                GlassStatusBadgeWidget(
                  label: badgeLabel!,
                  tone: statusTone,
                  icon: badgeIcon,
                ),
              ],
              const SizedBox(height: OpenfinSpacing.medium),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: OpenfinSpacing.extraSmall),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (metadataRows.isNotEmpty) ...<Widget>[
                const SizedBox(height: OpenfinSpacing.medium),
                GlassSurfaceWidget(
                  level: GlassSurfaceLevel.subtle,
                  enableBlur: false,
                  borderRadius: OpenfinRadius.medium,
                  padding: const EdgeInsets.all(OpenfinSpacing.small),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: metadataRows,
                  ),
                ),
              ],
              if ((primaryActionLabel != null &&
                      onPrimaryActionPressed != null) ||
                  (secondaryActionLabel != null &&
                      onSecondaryActionPressed != null)) ...<Widget>[
                const SizedBox(height: OpenfinSpacing.large),
                Wrap(
                  spacing: OpenfinSpacing.small,
                  runSpacing: OpenfinSpacing.small,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    if (primaryActionLabel != null &&
                        onPrimaryActionPressed != null)
                      GlassActionButtonWidget(
                        label: primaryActionLabel!,
                        icon: primaryActionIcon,
                        onPressed: onPrimaryActionPressed,
                      ),
                    if (secondaryActionLabel != null &&
                        onSecondaryActionPressed != null)
                      GlassActionButtonWidget(
                        label: secondaryActionLabel!,
                        icon: secondaryActionIcon,
                        variant: GlassButtonVariant.secondary,
                        onPressed: onSecondaryActionPressed,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

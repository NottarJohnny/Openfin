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

/// Reusable, zero-blur compact Glass inline error card with a primary Retry
/// action and an optional secondary action (for example **Open Settings** on
/// authentication expiry).
///
/// Designed for isolated section and carousel failures inside scrolling hubs
/// without consuming any `BackdropFilter` blur layer budget.
final class GlassInlineErrorCardWidget extends StatelessWidget {
  /// Creates a [GlassInlineErrorCardWidget].
  const GlassInlineErrorCardWidget({
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.tone = GlassStatusTone.danger,
    this.icon = Icons.error_outline_rounded,
    super.key,
  });

  /// Short localized heading describing the affected section or failure.
  final String title;

  /// Localized explanation shown beneath [title].
  final String message;

  /// Localized label for the primary retry action button.
  final String retryLabel;

  /// Callback invoked when the user taps the retry button.
  final VoidCallback onRetry;

  /// Optional localized label for a secondary recovery CTA (rendered only when
  /// both [secondaryActionLabel] and [onSecondaryAction] are non-null).
  final String? secondaryActionLabel;

  /// Optional callback invoked when the user taps the secondary recovery CTA.
  final VoidCallback? onSecondaryAction;

  /// Semantic status tone tinting the card border, icon, and surface fill.
  final GlassStatusTone tone;

  /// Leading icon reinforcing the error or warning semantics.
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
      padding: const EdgeInsets.all(OpenfinSpacing.medium),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: OpenfinSpacing.extraExtraSmall),
            child: Icon(
              icon,
              size: OpenfinSpacing.standardIconSize,
              color: toneColor,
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
                const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.small),
                Wrap(
                  spacing: OpenfinSpacing.small,
                  runSpacing: OpenfinSpacing.extraSmall,
                  children: <Widget>[
                    GlassActionButtonWidget(
                      label: retryLabel,
                      icon: Icons.refresh_rounded,
                      variant: GlassButtonVariant.secondary,
                      onPressed: onRetry,
                    ),
                    if (secondaryActionLabel != null &&
                        onSecondaryAction != null)
                      GlassActionButtonWidget(
                        label: secondaryActionLabel!,
                        variant: GlassButtonVariant.ghost,
                        onPressed: onSecondaryAction,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

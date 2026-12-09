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

/// Reusable, zero-blur Glass notice banner for informational notices,
/// OS-accessibility status explanations, unsupported-locale notices, and
/// dismissible non-blocking error messages.
final class GlassNoticeBannerWidget extends StatelessWidget {
  /// Creates a [GlassNoticeBannerWidget].
  const GlassNoticeBannerWidget({
    required this.title,
    required this.message,
    this.tone = GlassStatusTone.info,
    this.icon = Icons.info_outline_rounded,
    this.dismissLabel,
    this.onDismiss,
    super.key,
  });

  /// Short localized banner heading.
  final String title;

  /// Localized descriptive explanation shown beneath [title].
  final String message;

  /// Semantic tone tinting the banner border, icon, and subtle fill.
  final GlassStatusTone tone;

  /// Leading icon reinforcing the banner semantics.
  final IconData icon;

  /// Optional localized label for the dismiss action button (rendered only when
  /// both [dismissLabel] and [onDismiss] are non-null).
  final String? dismissLabel;

  /// Optional callback dismissing the banner.
  final VoidCallback? onDismiss;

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
                if (dismissLabel != null && onDismiss != null) ...<Widget>[
                  const SizedBox(height: OpenfinSpacing.extraSmall),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GlassActionButtonWidget(
                      label: dismissLabel!,
                      variant: GlassButtonVariant.ghost,
                      onPressed: onDismiss,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

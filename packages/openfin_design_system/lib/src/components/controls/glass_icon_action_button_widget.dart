import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';

/// Reusable zero-blur icon-only Glass secondary action button with accessible
/// `>= 44dp` (default `48dp`) hit target, localized [Tooltip], active state
/// highlight, semantic [tone], and inline loading spinner.
///
/// Used across Media Detail action bars (Favorite, Watched, Restart, Cancel
/// Request, Remove Media) and scrolling Episode cards (Watch, Toggle Watched)
/// without consuming any `BackdropFilter` GPU blur budget.
final class GlassIconActionButtonWidget extends StatelessWidget {
  /// Creates a [GlassIconActionButtonWidget].
  const GlassIconActionButtonWidget({
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.isActive = false,
    this.isLoading = false,
    this.tone = GlassStatusTone.neutral,
    this.size = OpenfinSpacing.minimumTouchTarget,
    this.iconSize = OpenfinSpacing.standardIconSize,
    this.focusNode,
    this.autofocus = false,
    super.key,
  });

  /// Opacity applied when the button is disabled and not actively loading.
  static const double _disabledOpacity = 0.42;

  /// Subtle tinted fill alpha applied when [isActive] or a non-neutral [tone]
  /// is highlighted.
  static const double _tintedFillAlpha = 0.18;

  /// Border alpha applied for non-neutral semantic tones in inactive state.
  static const double _tintedBorderAlpha = 0.55;

  /// Stroke width of the compact inline progress spinner.
  static const double _loadingStrokeWidth = 2.0;

  /// Icon displayed inside the button when not loading.
  final IconData icon;

  /// Localized tooltip and screen-reader semantic label.
  final String tooltip;

  /// Callback invoked on tap, or `null` to render disabled.
  final VoidCallback? onPressed;

  /// Highlights the button with an active accent/tone fill and rim.
  final bool isActive;

  /// Replaces [icon] with a compact spinner and blocks taps while `true`.
  final bool isLoading;

  /// Semantic color tone controlling active/accent tinting (for example
  /// [GlassStatusTone.danger] for destructive removal actions).
  final GlassStatusTone tone;

  /// Square touch-target dimension in logical pixels (minimum `44dp`).
  final double size;

  /// Dimension of [icon] (and loading spinner) in logical pixels.
  final double iconSize;

  /// Optional focus node allowing callers to focus this icon button.
  final FocusNode? focusNode;

  /// Requests focus automatically on mount when `true`.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final bool isInteractive = !isLoading && onPressed != null;

    final Color toneColor = tone == GlassStatusTone.neutral
        ? colorScheme.primary
        : glassTheme.resolveStatusColor(tone: tone, colorScheme: colorScheme);

    final Color baseFillColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color baseBorderColor = glassTheme.subtleSurface.resolveBorderColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );

    final Color effectiveFillColor = isActive
        ? (isReducedTransparencyActive
              ? toneColor
              : toneColor.withValues(alpha: _tintedFillAlpha))
        : (tone != GlassStatusTone.neutral && !isReducedTransparencyActive
              ? toneColor.withValues(alpha: _tintedFillAlpha * 0.65)
              : baseFillColor);

    final Color effectiveBorderColor = isActive
        ? toneColor
        : (tone != GlassStatusTone.neutral
              ? toneColor.withValues(alpha: _tintedBorderAlpha)
              : baseBorderColor);

    final Color effectiveIconColor = isActive
        ? (isReducedTransparencyActive
              ? OpenfinContrastResolver.selectAccessibleForegroundColor(
                  toneColor,
                )
              : toneColor)
        : (tone != GlassStatusTone.neutral ? toneColor : colorScheme.onSurface);

    final Widget indicatorContent = isLoading
        ? SizedBox(
            width: iconSize,
            height: iconSize,
            child: CircularProgressIndicator(
              strokeWidth: _loadingStrokeWidth,
              valueColor: AlwaysStoppedAnimation<Color>(effectiveIconColor),
            ),
          )
        : Icon(icon, size: iconSize, color: effectiveIconColor);

    return Semantics(
      button: true,
      enabled: isInteractive,
      selected: isActive,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Opacity(
          opacity: (isInteractive || isLoading) ? 1.0 : _disabledOpacity,
          child: SizedBox(
            width: size,
            height: size,
            child: GlassFocusFrameWidget(
              shape: BoxShape.circle,
              child: Material(
                color: effectiveFillColor,
                shape: CircleBorder(
                  side: BorderSide(
                    color: effectiveBorderColor,
                    width: isActive
                        ? OpenfinSpacing.selectedBorderWidth
                        : OpenfinSpacing.glassBorderWidth,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  focusNode: focusNode,
                  autofocus: autofocus,
                  onTap: isInteractive ? onPressed : null,
                  customBorder: const CircleBorder(),
                  child: Center(child: indicatorContent),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

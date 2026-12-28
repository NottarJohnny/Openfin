import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_button_variant.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';

/// Accessible (`>= 48dp` minimum height) Glass action button supporting
/// [GlassButtonVariant.primary], [GlassButtonVariant.secondary], and
/// [GlassButtonVariant.ghost] visual styles with guaranteed WCAG 2.1 AA ink
/// contrast.
final class GlassActionButtonWidget extends StatelessWidget {
  /// Creates a [GlassActionButtonWidget].
  const GlassActionButtonWidget({
    required this.label,
    required this.onPressed,
    this.variant = GlassButtonVariant.primary,
    this.icon,
    this.isExpanded = false,
    this.semanticsLabel,
    this.focusNode,
    this.autofocus = false,
    super.key,
  });

  /// Opacity applied when [onPressed] is `null`.
  static const double _disabledOpacity = 0.45;

  /// Localized visible label rendered inside the button.
  final String label;

  /// Callback invoked when tapped, or `null` to render disabled.
  final VoidCallback? onPressed;

  /// Visual emphasis level of the button.
  final GlassButtonVariant variant;

  /// Optional leading icon rendered alongside [label].
  final IconData? icon;

  /// Expands horizontally to fill available width when `true`.
  final bool isExpanded;

  /// Optional explicit screen-reader label; defaults to [label].
  final String? semanticsLabel;

  /// Optional focus node allowing callers to focus this button programmatically.
  final FocusNode? focusNode;

  /// Requests focus automatically on mount when `true`.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color backgroundColor = _resolveBackgroundColor(
      colorScheme: colorScheme,
      glassTheme: glassTheme,
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color foregroundColor = _resolveForegroundColor(
      colorScheme: colorScheme,
      backgroundColor: backgroundColor,
    );
    final Color? borderColor = _resolveBorderColor(
      glassTheme: glassTheme,
      isReducedTransparencyActive: isReducedTransparencyActive,
    );

    final Widget buttonInterior = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: OpenfinSpacing.minimumTouchTarget,
        minHeight: OpenfinSpacing.minimumTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OpenfinSpacing.medium,
          vertical: OpenfinSpacing.small,
        ),
        child: Row(
          mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: OpenfinSpacing.standardIconSize,
                color: foregroundColor,
              ),
              const SizedBox(width: OpenfinSpacing.extraSmall),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(color: foregroundColor),
              ),
            ),
          ],
        ),
      ),
    );

    final Widget interactiveButton = Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticsLabel ?? label,
      child: Opacity(
        opacity: onPressed != null ? 1.0 : _disabledOpacity,
        child: GlassFocusFrameWidget(
          borderRadius: OpenfinRadius.pill,
          child: Material(
            color: backgroundColor,
            shape: RoundedRectangleBorder(
              borderRadius: OpenfinRadius.pill,
              side: borderColor != null
                  ? BorderSide(color: borderColor)
                  : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              focusNode: focusNode,
              autofocus: autofocus,
              onTap: onPressed,
              borderRadius: OpenfinRadius.pill,
              child: buttonInterior,
            ),
          ),
        ),
      ),
    );

    if (isExpanded) {
      return SizedBox(width: double.infinity, child: interactiveButton);
    }
    return interactiveButton;
  }

  Color _resolveBackgroundColor({
    required ColorScheme colorScheme,
    required OpenfinGlassThemeExtension glassTheme,
    required bool isReducedTransparencyActive,
  }) {
    return switch (variant) {
      GlassButtonVariant.primary => colorScheme.primary,
      GlassButtonVariant.secondary => glassTheme.subtleSurface.resolveFillColor(
        isReducedTransparencyActive: isReducedTransparencyActive,
      ),
      GlassButtonVariant.ghost => Colors.transparent,
    };
  }

  Color _resolveForegroundColor({
    required ColorScheme colorScheme,
    required Color backgroundColor,
  }) {
    return switch (variant) {
      GlassButtonVariant.primary =>
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          backgroundColor,
        ),
      GlassButtonVariant.secondary => colorScheme.onSurface,
      GlassButtonVariant.ghost => colorScheme.onSurface,
    };
  }

  Color? _resolveBorderColor({
    required OpenfinGlassThemeExtension glassTheme,
    required bool isReducedTransparencyActive,
  }) {
    return switch (variant) {
      GlassButtonVariant.primary => null,
      GlassButtonVariant.secondary =>
        glassTheme.subtleSurface.resolveBorderColor(
          isReducedTransparencyActive: isReducedTransparencyActive,
        ),
      GlassButtonVariant.ghost => null,
    };
  }
}

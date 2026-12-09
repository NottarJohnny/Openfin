import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import 'glass_surface_widget.dart';

/// Lightweight, **zero-blur** interactive Glass card (`GlassSurfaceLevel.subtle`)
/// designed for scrolling media lists, episode rows, and Settings categories.
///
/// Strictly omits `BackdropFilter` so scrolling grids and lists maintain smooth
/// 60/120fps frame pacing on mobile and TV hardware while preserving Openfin's
/// translucent tint, crisp 1px specular border, and active selection highlight.
final class GlassCardWidget extends StatelessWidget {
  /// Creates a [GlassCardWidget].
  const GlassCardWidget({
    required this.child,
    this.onTap,
    this.isSelected = false,
    this.tintColor,
    this.borderRadius = OpenfinRadius.large,
    this.padding = const EdgeInsets.all(OpenfinSpacing.medium),
    this.semanticsLabel,
    super.key,
  });

  /// Card interior content.
  final Widget child;

  /// Optional tap callback making the card interactive with ripple feedback.
  final VoidCallback? onTap;

  /// Highlights the card rim and subtle fill tint when `true`.
  final bool isSelected;

  /// Optional contextual accent tint blended subtly into the card fill.
  final Color? tintColor;

  /// Corner rounding applied to both the Glass surface and ink splash clip.
  final BorderRadius borderRadius;

  /// Internal padding around [child].
  final EdgeInsetsGeometry padding;

  /// Optional accessibility label announced by screen readers.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color? effectiveTintColor = isSelected
        ? (tintColor ?? colorScheme.primary)
        : tintColor;

    final Widget surfaceContent = GlassSurfaceWidget(
      level: GlassSurfaceLevel.subtle,
      enableBlur: false,
      borderRadius: borderRadius,
      isSelected: isSelected,
      tintColor: effectiveTintColor,
      child: Material(
        color: Colors.transparent,
        child: onTap != null
            ? InkWell(
                borderRadius: borderRadius,
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      ),
    );

    if (semanticsLabel == null && onTap == null) {
      return surfaceContent;
    }

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: semanticsLabel,
      child: surfaceContent,
    );
  }
}

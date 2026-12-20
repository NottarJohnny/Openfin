import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/glass_surface_style.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';

/// Core Liquid Glass container primitive enforcing Openfin's four
/// [GlassSurfaceLevel] tiers, specular 1px borders, subtle top inner highlight,
/// GPU blur budget, and global Reduced Transparency fallback.
///
/// ### GPU Blur Budget & Accessibility Invariants
/// - `GlassSurfaceLevel.subtle` always uses `0.0` blur sigma so scrolling list
///   items and cards never instantiate `BackdropFilter`.
/// - Passing `enableBlur: false` suppresses `BackdropFilter` for nested
///   previews mounted inside an already-blurred `regular` or `elevated` pane,
///   guaranteeing `<= 2` active blur layers in every visual region.
/// - Whenever `context.isReducedTransparencyActive` is `true` (either user
///   preference or OS high-contrast mode), `BackdropFilter` is omitted globally
///   and the surface renders its calibrated high-contrast opaque fill and
///   border.
final class GlassSurfaceWidget extends StatelessWidget {
  /// Creates a [GlassSurfaceWidget].
  const GlassSurfaceWidget({
    required this.child,
    this.level = GlassSurfaceLevel.regular,
    this.enableBlur = true,
    this.borderRadius = OpenfinRadius.large,
    this.padding,
    this.margin,
    this.tintColor,
    this.borderColorOverride,
    this.borderWidthOverride,
    this.isSelected = false,
    super.key,
  });

  /// Subtle tint overlay alpha applied when [tintColor] is supplied.
  static const double _tintOverlayAlpha = 0.14;

  /// Higher-visibility tint alpha applied in Reduced Transparency mode.
  static const double _opaqueTintOverlayAlpha = 0.22;

  /// Top inner highlight vertical stop as a fraction of container height.
  static const double _innerHighlightEndStop = 0.28;

  /// Content displayed inside the Glass surface.
  final Widget child;

  /// Visual tier controlling fill opacity, border luminosity, shadow, and blur.
  final GlassSurfaceLevel level;

  /// Allows callers to explicitly disable `BackdropFilter` (for example,
  /// nested sample previews rendered inside an already-blurred Detail pane).
  final bool enableBlur;

  /// Corner rounding applied to both the surface border and its backdrop clip.
  final BorderRadius borderRadius;

  /// Optional internal padding around [child].
  final EdgeInsetsGeometry? padding;

  /// Optional external margin outside the Glass surface shadow box.
  final EdgeInsetsGeometry? margin;

  /// Optional semantic or accent tint blended gently into the surface fill.
  final Color? tintColor;

  /// Optional explicit border color overriding the tier default.
  final Color? borderColorOverride;

  /// Optional explicit border width overriding the tier default.
  final double? borderWidthOverride;

  /// Highlights the Glass rim using the active primary accent color when `true`.
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final GlassSurfaceStyle surfaceStyle = glassTheme.styleForLevel(level);

    // Strictly gate BackdropFilter on blur budget (`enableBlur` + non-zero tier
    // sigma) and accessibility (`!isReducedTransparencyActive`).
    final bool shouldApplyBackdropBlur =
        enableBlur &&
        !isReducedTransparencyActive &&
        surfaceStyle.blurSigma > 0.0;

    final Color baseFillColor = surfaceStyle.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color effectiveFillColor = _resolveEffectiveFillColor(
      baseFillColor: baseFillColor,
      isReducedTransparencyActive: isReducedTransparencyActive,
    );

    final Color effectiveBorderColor =
        borderColorOverride ??
        (isSelected
            ? colorScheme.primary
            : surfaceStyle.resolveBorderColor(
                isReducedTransparencyActive: isReducedTransparencyActive,
              ));
    final double effectiveBorderWidth =
        borderWidthOverride ??
        (isSelected
            ? OpenfinSpacing.selectedBorderWidth
            : surfaceStyle.borderWidth);

    final Widget decoratedSurface = DecoratedBox(
      decoration: BoxDecoration(
        color: effectiveFillColor,
        borderRadius: borderRadius,
        border: Border.all(
          color: effectiveBorderColor,
          width: effectiveBorderWidth,
        ),
        // Subtle top-edge inner specular sheen gives Liquid Glass depth in
        // translucent mode; omitted in Reduced Transparency for crisp flat clarity.
        gradient: isReducedTransparencyActive
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const <double>[0.0, _innerHighlightEndStop],
                colors: <Color>[
                  surfaceStyle.innerHighlightColor,
                  surfaceStyle.innerHighlightColor.withValues(alpha: 0.0),
                ],
              ),
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );

    // WHY: Hosting the optional `BackdropFilter` in a fixed background
    // `Positioned.fill` slot keeps `decoratedSurface` at a stable element slot
    // so live `enableBlur` transitions (such as disabling Master blur under a
    // compact popup, deferring popup blur until settled, or toggling Reduced
    // Transparency) never unmount stateful children or reset scroll offsets.
    final Widget surfaceContent = Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        Positioned.fill(
          child: shouldApplyBackdropBlur
              ? BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: surfaceStyle.blurSigma,
                    sigmaY: surfaceStyle.blurSigma,
                  ),
                  child: const SizedBox.expand(),
                )
              : const SizedBox.shrink(),
        ),
        decoratedSurface,
      ],
    );

    final Widget clippedSurface = ClipRRect(
      borderRadius: borderRadius,
      child: surfaceContent,
    );

    final bool hasElevationShadow =
        surfaceStyle.shadowBlurRadius > 0.0 && surfaceStyle.shadowColor.a > 0.0;

    final Widget shadowedSurface = hasElevationShadow
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: surfaceStyle.shadowColor,
                  blurRadius: surfaceStyle.shadowBlurRadius,
                  offset: surfaceStyle.shadowOffset,
                ),
              ],
            ),
            child: clippedSurface,
          )
        : clippedSurface;

    if (margin != null) {
      return Padding(padding: margin!, child: shadowedSurface);
    }
    return shadowedSurface;
  }

  Color _resolveEffectiveFillColor({
    required Color baseFillColor,
    required bool isReducedTransparencyActive,
  }) {
    final Color? customTint = tintColor;
    if (customTint == null) {
      return baseFillColor;
    }
    final double overlayAlpha = isReducedTransparencyActive
        ? _opaqueTintOverlayAlpha
        : _tintOverlayAlpha;
    return Color.alphaBlend(
      customTint.withValues(alpha: overlayAlpha),
      baseFillColor,
    );
  }
}

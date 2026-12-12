import 'package:material_ui/material_ui.dart';

import '../layout/glass_ambient_palette.dart';
import '../tokens/glass_status_tone.dart';
import '../tokens/glass_surface_level.dart';
import 'glass_surface_style.dart';

/// [ThemeExtension] carrying Openfin's complete **Dark Cinema + Liquid Glass**
/// surface styles, ambient backdrop palette, readability scrims, semantic
/// status colors, and user-level Reduced Transparency flag.
@immutable
final class OpenfinGlassThemeExtension
    extends ThemeExtension<OpenfinGlassThemeExtension> {
  /// Creates an [OpenfinGlassThemeExtension].
  const OpenfinGlassThemeExtension({
    required this.canvasColor,
    required this.ambientPalette,
    required this.subtleSurface,
    required this.regularSurface,
    required this.elevatedSurface,
    required this.dockSurface,
    required this.scrimTopColor,
    required this.scrimBottomColor,
    required this.positiveColor,
    required this.warningColor,
    required this.infoColor,
    required this.dangerColor,
    required this.isReducedTransparencyEnabled,
  });

  /// Base canvas background behind the ambient radial glows (`#09090D` in Dark
  /// Cinema, `#E4E0DA` in Warm Alabaster Cinema).
  final Color canvasColor;

  /// Active 3-glow ambient backdrop palette derived from the 3-role accent
  /// colors.
  final GlassAmbientPalette ambientPalette;

  /// Zero-blur subtle Glass tier reserved for scrolling cards and nested items.
  final GlassSurfaceStyle subtleSurface;

  /// Primary structural Glass tier reserved for floating Master/Detail panes.
  final GlassSurfaceStyle regularSurface;

  /// Elevated Glass tier reserved for modals, sheets, and floating overlays.
  final GlassSurfaceStyle elevatedSurface;

  /// Floating pill Glass tier reserved for `FloatingGlassDockWidget`.
  final GlassSurfaceStyle dockSurface;

  /// Top color stop of `GlassReadabilityScrimWidget` over hero headers/posters.
  final Color scrimTopColor;

  /// Bottom color stop of `GlassReadabilityScrimWidget` guaranteeing WCAG AA
  /// legibility for overlaid titles and metadata.
  final Color scrimBottomColor;

  /// Semantic positive / available accent color.
  final Color positiveColor;

  /// Semantic warning / pending accent color.
  final Color warningColor;

  /// Semantic informational / preview accent color.
  final Color infoColor;

  /// Semantic error / destructive accent color.
  final Color dangerColor;

  /// Whether the user's explicit Reduced Transparency preference is enabled.
  ///
  /// Widgets should normally read `context.isReducedTransparencyActive`, which
  /// combines this flag with `MediaQuery.highContrastOf(context)`.
  final bool isReducedTransparencyEnabled;

  /// Returns the [GlassSurfaceStyle] corresponding to [surfaceLevel].
  GlassSurfaceStyle styleForLevel(GlassSurfaceLevel surfaceLevel) {
    return switch (surfaceLevel) {
      GlassSurfaceLevel.subtle => subtleSurface,
      GlassSurfaceLevel.regular => regularSurface,
      GlassSurfaceLevel.elevated => elevatedSurface,
      GlassSurfaceLevel.dock => dockSurface,
    };
  }

  /// Resolves a semantic [GlassStatusTone] into a calibrated base [Color] using
  /// the active [colorScheme] and semantic theme tokens.
  Color resolveStatusColor({
    required GlassStatusTone tone,
    required ColorScheme colorScheme,
  }) {
    return switch (tone) {
      GlassStatusTone.neutral => colorScheme.surfaceContainerHighest,
      GlassStatusTone.primary => colorScheme.primary,
      GlassStatusTone.secondary => colorScheme.secondary,
      GlassStatusTone.tertiary => colorScheme.tertiary,
      GlassStatusTone.positive => positiveColor,
      GlassStatusTone.warning => warningColor,
      GlassStatusTone.info => infoColor,
      GlassStatusTone.danger => dangerColor,
    };
  }

  @override
  OpenfinGlassThemeExtension copyWith({
    Color? canvasColor,
    GlassAmbientPalette? ambientPalette,
    GlassSurfaceStyle? subtleSurface,
    GlassSurfaceStyle? regularSurface,
    GlassSurfaceStyle? elevatedSurface,
    GlassSurfaceStyle? dockSurface,
    Color? scrimTopColor,
    Color? scrimBottomColor,
    Color? positiveColor,
    Color? warningColor,
    Color? infoColor,
    Color? dangerColor,
    bool? isReducedTransparencyEnabled,
  }) {
    return OpenfinGlassThemeExtension(
      canvasColor: canvasColor ?? this.canvasColor,
      ambientPalette: ambientPalette ?? this.ambientPalette,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      regularSurface: regularSurface ?? this.regularSurface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      dockSurface: dockSurface ?? this.dockSurface,
      scrimTopColor: scrimTopColor ?? this.scrimTopColor,
      scrimBottomColor: scrimBottomColor ?? this.scrimBottomColor,
      positiveColor: positiveColor ?? this.positiveColor,
      warningColor: warningColor ?? this.warningColor,
      infoColor: infoColor ?? this.infoColor,
      dangerColor: dangerColor ?? this.dangerColor,
      isReducedTransparencyEnabled:
          isReducedTransparencyEnabled ?? this.isReducedTransparencyEnabled,
    );
  }

  @override
  OpenfinGlassThemeExtension lerp(
    ThemeExtension<OpenfinGlassThemeExtension>? other,
    double factor,
  ) {
    if (other is! OpenfinGlassThemeExtension) {
      return this;
    }
    return OpenfinGlassThemeExtension(
      canvasColor: Color.lerp(canvasColor, other.canvasColor, factor)!,
      ambientPalette: GlassAmbientPalette.lerp(
        ambientPalette,
        other.ambientPalette,
        factor,
      ),
      subtleSurface: GlassSurfaceStyle.lerp(
        subtleSurface,
        other.subtleSurface,
        factor,
      ),
      regularSurface: GlassSurfaceStyle.lerp(
        regularSurface,
        other.regularSurface,
        factor,
      ),
      elevatedSurface: GlassSurfaceStyle.lerp(
        elevatedSurface,
        other.elevatedSurface,
        factor,
      ),
      dockSurface: GlassSurfaceStyle.lerp(
        dockSurface,
        other.dockSurface,
        factor,
      ),
      scrimTopColor: Color.lerp(scrimTopColor, other.scrimTopColor, factor)!,
      scrimBottomColor: Color.lerp(
        scrimBottomColor,
        other.scrimBottomColor,
        factor,
      )!,
      positiveColor: Color.lerp(positiveColor, other.positiveColor, factor)!,
      warningColor: Color.lerp(warningColor, other.warningColor, factor)!,
      infoColor: Color.lerp(infoColor, other.infoColor, factor)!,
      dangerColor: Color.lerp(dangerColor, other.dangerColor, factor)!,
      isReducedTransparencyEnabled: factor < 0.5
          ? isReducedTransparencyEnabled
          : other.isReducedTransparencyEnabled,
    );
  }
}

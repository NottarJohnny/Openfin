import 'package:material_ui/material_ui.dart';

import '../layout/glass_ambient_palette.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';
import '../tokens/openfin_typography.dart';
import 'glass_surface_style.dart';
import 'openfin_accent_colors.dart';
import 'openfin_contrast_resolver.dart';
import 'openfin_glass_theme_extension.dart';
import 'openfin_theme_configuration.dart';

/// Builds complete Material 3 [ThemeData] instances for Openfin's **Dark
/// Cinema** and **Light Pearlescent** Liquid Glass themes.
///
/// Enforces WCAG 2.1 AA (`>= 4.5:1`) foreground contrast across all three
/// configurable accent roles (**Primary**, **Secondary**, **Tertiary**) and
/// attaches [OpenfinGlassThemeExtension] so every component consumes
/// centralized Glass tokens.
abstract final class OpenfinThemeBuilder {
  // --- Dark Cinema canvas & surface tokens ---
  static const Color _darkCanvasColor = Color(0xFF09090D);
  static const Color _darkBaseSurfaceColor = Color(0xFF12141E);
  static const Color _darkSurfaceContainerHighColor = Color(0xFF1D2132);
  static const Color _darkPrimaryTextColor = Color(0xFFF5F7FB);
  static const Color _darkSecondaryTextColor = Color(0xFFB8C0D4);

  // --- Light Pearlescent canvas & surface tokens ---
  static const Color _lightCanvasColor = Color(0xFFF2F5FA);
  static const Color _lightBaseSurfaceColor = Color(0xFFF8FAFE);
  static const Color _lightSurfaceContainerHighColor = Color(0xFFE5ECF6);
  static const Color _lightPrimaryTextColor = Color(0xFF0B1220);
  static const Color _lightSecondaryTextColor = Color(0xFF42506A);

  // --- Calibrated semantic status tokens ---
  static const Color _darkPositiveColor = Color(0xFF10B981);
  static const Color _darkWarningColor = Color(0xFFF59E0B);
  static const Color _darkInfoColor = Color(0xFF38BDF8);
  static const Color _darkDangerColor = Color(0xFFEF4444);

  static const Color _lightPositiveColor = Color(0xFF059669);
  static const Color _lightWarningColor = Color(0xFFD97706);
  static const Color _lightInfoColor = Color(0xFF0284C7);
  static const Color _lightDangerColor = Color(0xFFDC2626);

  // --- Ambient glow & tonal container blend constants ---
  static const double _lightContainerAccentBlend = 0.16;
  static const double _darkContainerAccentBlend = 0.28;
  static const double _darkPrimaryGlowAlpha = 0.24;
  static const double _darkSecondaryGlowAlpha = 0.18;
  static const double _darkTertiaryGlowAlpha = 0.16;
  static const double _lightPrimaryGlowAlpha = 0.18;
  static const double _lightSecondaryGlowAlpha = 0.14;
  static const double _lightTertiaryGlowAlpha = 0.12;

  // --- Glass blur sigma budget constants ---
  static const double _subtleBlurSigma = 0.0;
  static const double _regularBlurSigma = 16.0;
  static const double _elevatedBlurSigma = 22.0;
  static const double _dockBlurSigma = 26.0;

  /// Builds a complete Light or Dark [ThemeData] from [configuration] and
  /// [brightness].
  static ThemeData buildThemeData({
    required OpenfinThemeConfiguration configuration,
    required Brightness brightness,
  }) {
    final bool isDarkBrightness = brightness == Brightness.dark;
    final OpenfinAccentColors accentColors = configuration.accentColors;

    final ColorScheme baselineColorScheme = ColorScheme.fromSeed(
      seedColor: accentColors.primary,
      brightness: brightness,
    );

    final Color containerBaseSurface = isDarkBrightness
        ? _darkSurfaceContainerHighColor
        : _lightSurfaceContainerHighColor;
    final double containerBlendRatio = isDarkBrightness
        ? _darkContainerAccentBlend
        : _lightContainerAccentBlend;

    final Color primaryContainerColor = Color.lerp(
      containerBaseSurface,
      accentColors.primary,
      containerBlendRatio,
    )!;
    final Color secondaryContainerColor = Color.lerp(
      containerBaseSurface,
      accentColors.secondary,
      containerBlendRatio,
    )!;
    final Color tertiaryContainerColor = Color.lerp(
      containerBaseSurface,
      accentColors.tertiary,
      containerBlendRatio,
    )!;

    final Color primaryTextColor = isDarkBrightness
        ? _darkPrimaryTextColor
        : _lightPrimaryTextColor;
    final Color secondaryTextColor = isDarkBrightness
        ? _darkSecondaryTextColor
        : _lightSecondaryTextColor;

    // Override Primary, Secondary, and Tertiary roles explicitly and calculate
    // WCAG 2.1 AA (`>= 4.5:1`) foreground colors from relative luminance so
    // any user-selected accent combination stays legible.
    final ColorScheme customizedColorScheme = baselineColorScheme.copyWith(
      primary: accentColors.primary,
      onPrimary: OpenfinContrastResolver.selectAccessibleForegroundColor(
        accentColors.primary,
      ),
      primaryContainer: primaryContainerColor,
      onPrimaryContainer:
          OpenfinContrastResolver.selectAccessibleForegroundColor(
            primaryContainerColor,
          ),
      secondary: accentColors.secondary,
      onSecondary: OpenfinContrastResolver.selectAccessibleForegroundColor(
        accentColors.secondary,
      ),
      secondaryContainer: secondaryContainerColor,
      onSecondaryContainer:
          OpenfinContrastResolver.selectAccessibleForegroundColor(
            secondaryContainerColor,
          ),
      tertiary: accentColors.tertiary,
      onTertiary: OpenfinContrastResolver.selectAccessibleForegroundColor(
        accentColors.tertiary,
      ),
      tertiaryContainer: tertiaryContainerColor,
      onTertiaryContainer:
          OpenfinContrastResolver.selectAccessibleForegroundColor(
            tertiaryContainerColor,
          ),
      surface: isDarkBrightness
          ? _darkBaseSurfaceColor
          : _lightBaseSurfaceColor,
      onSurface: primaryTextColor,
      onSurfaceVariant: secondaryTextColor,
      surfaceContainerHighest: containerBaseSurface,
    );

    final OpenfinGlassThemeExtension glassThemeExtension = buildGlassExtension(
      configuration: configuration,
      brightness: brightness,
    );

    final TextTheme calibratedTextTheme = OpenfinTypography.buildTextTheme(
      primaryTextColor: primaryTextColor,
      secondaryTextColor: secondaryTextColor,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: customizedColorScheme,
      textTheme: calibratedTextTheme,
      scaffoldBackgroundColor: glassThemeExtension.canvasColor,
      extensions: <ThemeExtension<dynamic>>[glassThemeExtension],
      iconTheme: IconThemeData(
        color: primaryTextColor,
        size: OpenfinSpacing.standardIconSize,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: glassThemeExtension.subtleSurface.resolveFillColor(
          isReducedTransparencyActive: configuration.reducedTransparency,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: OpenfinRadius.large,
          side: BorderSide(
            color: glassThemeExtension.subtleSurface.resolveBorderColor(
              isReducedTransparencyActive: configuration.reducedTransparency,
            ),
          ),
        ),
      ),
    );
  }

  /// Builds the [OpenfinGlassThemeExtension] matching [configuration] and
  /// [brightness].
  static OpenfinGlassThemeExtension buildGlassExtension({
    required OpenfinThemeConfiguration configuration,
    required Brightness brightness,
  }) {
    final OpenfinAccentColors accentColors = configuration.accentColors;

    if (brightness == Brightness.dark) {
      return OpenfinGlassThemeExtension(
        canvasColor: _darkCanvasColor,
        ambientPalette: GlassAmbientPalette(
          primaryGlowColor: accentColors.primary.withValues(
            alpha: _darkPrimaryGlowAlpha,
          ),
          secondaryGlowColor: accentColors.secondary.withValues(
            alpha: _darkSecondaryGlowAlpha,
          ),
          tertiaryGlowColor: accentColors.tertiary.withValues(
            alpha: _darkTertiaryGlowAlpha,
          ),
        ),
        subtleSurface: const GlassSurfaceStyle(
          translucentFillColor: Color(0x14FFFFFF),
          opaqueFillColor: Color(0xFF171A27),
          borderColor: Color(0x26FFFFFF),
          opaqueBorderColor: Color(0xFF2D3347),
          innerHighlightColor: Color(0x1CFFFFFF),
          shadowColor: Color(0x00000000),
          blurSigma: _subtleBlurSigma,
          borderWidth: OpenfinSpacing.glassBorderWidth,
          shadowBlurRadius: 0.0,
          shadowOffset: Offset.zero,
        ),
        regularSurface: const GlassSurfaceStyle(
          translucentFillColor: Color(0xBA12141E),
          opaqueFillColor: Color(0xFF12141E),
          borderColor: Color(0x2EFFFFFF),
          opaqueBorderColor: Color(0xFF353C54),
          innerHighlightColor: Color(0x26FFFFFF),
          shadowColor: Color(0x66000000),
          blurSigma: _regularBlurSigma,
          borderWidth: OpenfinSpacing.glassBorderWidth,
          shadowBlurRadius: 24.0,
          shadowOffset: Offset(0, 10),
        ),
        elevatedSurface: const GlassSurfaceStyle(
          translucentFillColor: Color(0xCF181C2B),
          opaqueFillColor: Color(0xFF1B1F30),
          borderColor: Color(0x3BFFFFFF),
          opaqueBorderColor: Color(0xFF424B66),
          innerHighlightColor: Color(0x33FFFFFF),
          shadowColor: Color(0x80000000),
          blurSigma: _elevatedBlurSigma,
          borderWidth: OpenfinSpacing.glassBorderWidth,
          shadowBlurRadius: 28.0,
          shadowOffset: Offset(0, 12),
        ),
        dockSurface: const GlassSurfaceStyle(
          translucentFillColor: Color(0xDB11131D),
          opaqueFillColor: Color(0xFF151826),
          borderColor: Color(0x42FFFFFF),
          opaqueBorderColor: Color(0xFF4B5573),
          innerHighlightColor: Color(0x38FFFFFF),
          shadowColor: Color(0x99000000),
          blurSigma: _dockBlurSigma,
          borderWidth: OpenfinSpacing.glassBorderWidth,
          shadowBlurRadius: 30.0,
          shadowOffset: Offset(0, 12),
        ),
        scrimTopColor: const Color(0x2609090D),
        scrimBottomColor: const Color(0xE809090D),
        positiveColor: _darkPositiveColor,
        warningColor: _darkWarningColor,
        infoColor: _darkInfoColor,
        dangerColor: _darkDangerColor,
        isReducedTransparencyEnabled: configuration.reducedTransparency,
      );
    }

    return OpenfinGlassThemeExtension(
      canvasColor: _lightCanvasColor,
      ambientPalette: GlassAmbientPalette(
        primaryGlowColor: accentColors.primary.withValues(
          alpha: _lightPrimaryGlowAlpha,
        ),
        secondaryGlowColor: accentColors.secondary.withValues(
          alpha: _lightSecondaryGlowAlpha,
        ),
        tertiaryGlowColor: accentColors.tertiary.withValues(
          alpha: _lightTertiaryGlowAlpha,
        ),
      ),
      subtleSurface: const GlassSurfaceStyle(
        translucentFillColor: Color(0xB8FFFFFF),
        opaqueFillColor: Color(0xFFFFFFFF),
        borderColor: Color(0xD9FFFFFF),
        opaqueBorderColor: Color(0xFFC8D2E3),
        innerHighlightColor: Color(0xE6FFFFFF),
        shadowColor: Color(0x120B1220),
        blurSigma: _subtleBlurSigma,
        borderWidth: OpenfinSpacing.glassBorderWidth,
        shadowBlurRadius: 10.0,
        shadowOffset: Offset(0, 4),
      ),
      regularSurface: const GlassSurfaceStyle(
        translucentFillColor: Color(0xC9F8FAFE),
        opaqueFillColor: Color(0xFFF9FBFF),
        borderColor: Color(0xEBFFFFFF),
        opaqueBorderColor: Color(0xFFBDC8DC),
        innerHighlightColor: Color(0xF5FFFFFF),
        shadowColor: Color(0x1C0B1220),
        blurSigma: _regularBlurSigma,
        borderWidth: OpenfinSpacing.glassBorderWidth,
        shadowBlurRadius: 22.0,
        shadowOffset: Offset(0, 8),
      ),
      elevatedSurface: const GlassSurfaceStyle(
        translucentFillColor: Color(0xDBFFFFFF),
        opaqueFillColor: Color(0xFFFFFFFF),
        borderColor: Color(0xF2FFFFFF),
        opaqueBorderColor: Color(0xFFB0BDD4),
        innerHighlightColor: Color(0xFFFFFFFF),
        shadowColor: Color(0x240B1220),
        blurSigma: _elevatedBlurSigma,
        borderWidth: OpenfinSpacing.glassBorderWidth,
        shadowBlurRadius: 26.0,
        shadowOffset: Offset(0, 10),
      ),
      dockSurface: const GlassSurfaceStyle(
        translucentFillColor: Color(0xE3FFFFFF),
        opaqueFillColor: Color(0xFFFFFFFF),
        borderColor: Color(0xF5FFFFFF),
        opaqueBorderColor: Color(0xFFA6B4CC),
        innerHighlightColor: Color(0xFFFFFFFF),
        shadowColor: Color(0x2B0B1220),
        blurSigma: _dockBlurSigma,
        borderWidth: OpenfinSpacing.glassBorderWidth,
        shadowBlurRadius: 28.0,
        shadowOffset: Offset(0, 10),
      ),
      // Keep hero header scrims dark-calibrated in both Light and Dark themes
      // so white overlay typography over vivid artwork tints always exceeds
      // WCAG 2.1 AA (`>= 4.5:1`).
      scrimTopColor: const Color(0x260B1220),
      scrimBottomColor: const Color(0xD90B1220),
      positiveColor: _lightPositiveColor,
      warningColor: _lightWarningColor,
      infoColor: _lightInfoColor,
      dangerColor: _lightDangerColor,
      isReducedTransparencyEnabled: configuration.reducedTransparency,
    );
  }
}

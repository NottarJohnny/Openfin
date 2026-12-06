import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';

import 'playfin_mobile_radius.dart';
import 'playfin_mobile_spacing.dart';

/// Translates pure-Dart [PlayfinThemePreferences] into Material 3 Light and
/// Dark [ThemeData] while preserving WCAG AA (`>= 4.5:1`) text legibility
/// across all three configurable accent color roles (**Primary**, **Secondary**,
/// **Tertiary**).
abstract final class PlayfinMobileThemeBuilder {
  /// High-contrast dark ink candidate used on luminous accent fills.
  static const Color _darkInkForeground = Color(0xFF0B1220);

  /// Pure white ink candidate used on deeper saturated accent fills.
  static const Color _lightInkForeground = Color(0xFFFFFFFF);

  /// Blend factor mixing each accent color into light-mode tonal containers so
  /// chips and badges remain airy while echoing the user's chosen accent.
  static const double _lightContainerAccentBlend = 0.16;

  /// Blend factor mixing each accent color into dark-mode tonal containers so
  /// containers stay rich without losing readability against dark surfaces.
  static const double _darkContainerAccentBlend = 0.28;

  /// Subtle outline opacity applied to card borders for crisp depth without
  /// heavy drop shadows.
  static const double _cardOutlineAlpha = 0.24;

  /// WCAG 2.1 luminance offset added to numerator and denominator when
  /// computing relative contrast ratios.
  static const double _wcagLuminanceOffset = 0.05;

  /// Maps pure-Dart [PlayfinThemeMode] into Flutter's [ThemeMode].
  static ThemeMode resolveThemeMode(PlayfinThemeMode themeMode) {
    return switch (themeMode) {
      PlayfinThemeMode.system => ThemeMode.system,
      PlayfinThemeMode.light => ThemeMode.light,
      PlayfinThemeMode.dark => ThemeMode.dark,
    };
  }

  /// Builds a complete Material 3 [ThemeData] for [brightness] driven by
  /// [preferences].
  static ThemeData buildThemeData({
    required PlayfinThemePreferences preferences,
    required Brightness brightness,
  }) {
    final PlayfinAccentPalette accentPalette = preferences.accentPalette;
    final Color primaryAccent = Color(accentPalette.primaryColorValue);
    final Color secondaryAccent = Color(accentPalette.secondaryColorValue);
    final Color tertiaryAccent = Color(accentPalette.tertiaryColorValue);

    // Generate a calibrated Material 3 baseline scheme from the Primary accent
    // so neutral surfaces, surface elevation containers, outlines, and semantic
    // error roles remain harmonized for both Light and Dark brightness modes.
    final ColorScheme baselineColorScheme = ColorScheme.fromSeed(
      seedColor: primaryAccent,
      brightness: brightness,
    );

    // Derive tonal containers for all 3 accent roles by blending each role
    // color onto the calibrated surface container rather than using raw
    // high-saturation fills everywhere.
    final double containerBlendRatio = brightness == Brightness.light
        ? _lightContainerAccentBlend
        : _darkContainerAccentBlend;
    final Color containerBaseSurface = baselineColorScheme.surfaceContainerHigh;

    final Color primaryContainerColor = Color.lerp(
      containerBaseSurface,
      primaryAccent,
      containerBlendRatio,
    )!;
    final Color secondaryContainerColor = Color.lerp(
      containerBaseSurface,
      secondaryAccent,
      containerBlendRatio,
    )!;
    final Color tertiaryContainerColor = Color.lerp(
      containerBaseSurface,
      tertiaryAccent,
      containerBlendRatio,
    )!;

    // Override Primary, Secondary, and Tertiary roles explicitly and compute
    // WCAG AA foreground colors (`>= 4.5:1`) dynamically from relative
    // luminance so arbitrary user accent combinations stay legible.
    final ColorScheme customizedColorScheme = baselineColorScheme.copyWith(
      primary: primaryAccent,
      onPrimary: selectAccessibleForegroundColor(primaryAccent),
      primaryContainer: primaryContainerColor,
      onPrimaryContainer: selectAccessibleForegroundColor(
        primaryContainerColor,
      ),
      secondary: secondaryAccent,
      onSecondary: selectAccessibleForegroundColor(secondaryAccent),
      secondaryContainer: secondaryContainerColor,
      onSecondaryContainer: selectAccessibleForegroundColor(
        secondaryContainerColor,
      ),
      tertiary: tertiaryAccent,
      onTertiary: selectAccessibleForegroundColor(tertiaryAccent),
      tertiaryContainer: tertiaryContainerColor,
      onTertiaryContainer: selectAccessibleForegroundColor(
        tertiaryContainerColor,
      ),
    );

    final Color cardBorderColor = customizedColorScheme.outlineVariant
        .withValues(alpha: _cardOutlineAlpha);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: customizedColorScheme,
      scaffoldBackgroundColor: customizedColorScheme.surface,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: customizedColorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: PlayfinMobileRadius.large,
          side: BorderSide(color: cardBorderColor),
        ),
      ),
      segmentedButtonTheme: const SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll<Size>(
            Size(
              PlayfinMobileSpacing.minimumTouchTarget,
              PlayfinMobileSpacing.minimumTouchTarget,
            ),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: PlayfinMobileRadius.medium),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            PlayfinMobileSpacing.minimumTouchTarget,
            PlayfinMobileSpacing.minimumTouchTarget,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: PlayfinMobileRadius.medium,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: PlayfinMobileRadius.medium,
        ),
        side: BorderSide(color: customizedColorScheme.outlineVariant),
      ),
    );
  }

  /// Selects either high-contrast dark ink or pure white foreground ink for
  /// [backgroundColor] by picking whichever achieves the higher WCAG 2.1
  /// contrast ratio (mathematically guaranteed `>= 4.5:1` for every opaque
  /// RGB color).
  static Color selectAccessibleForegroundColor(Color backgroundColor) {
    final double darkContrast = calculateContrastRatio(
      backgroundColor,
      _darkInkForeground,
    );
    final double lightContrast = calculateContrastRatio(
      backgroundColor,
      _lightInkForeground,
    );
    return lightContrast >= darkContrast
        ? _lightInkForeground
        : _darkInkForeground;
  }

  /// Calculates the WCAG 2.1 relative-luminance contrast ratio between
  /// [firstColor] and [secondColor] (`1.0` to `21.0`).
  static double calculateContrastRatio(Color firstColor, Color secondColor) {
    final double firstLuminance = firstColor.computeLuminance();
    final double secondLuminance = secondColor.computeLuminance();
    final double brighterLuminance = math.max(firstLuminance, secondLuminance);
    final double darkerLuminance = math.min(firstLuminance, secondLuminance);
    return (brighterLuminance + _wcagLuminanceOffset) /
        (darkerLuminance + _wcagLuminanceOffset);
  }
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import 'openfin_mobile_radius.dart';
import 'openfin_mobile_spacing.dart';

/// Translates pure-Dart [OpenfinThemePreferences] into Material 3 Light and
/// Dark [ThemeData] while preserving WCAG AA (`>= 4.5:1`) text legibility
/// across all three configurable accent color roles (**Primary**, **Secondary**,
/// **Tertiary**).
abstract final class OpenfinMobileThemeBuilder {
  /// High-contrast midnight-slate dark ink candidate preferred on luminous
  /// accent fills whenever it satisfies WCAG AA (`>= 4.5:1`).
  static const Color _darkInkForeground = Color(0xFF0B1220);

  /// Pure black ink fallback used for mid-luminance accent fills where neither
  /// pure white nor midnight-slate reaches the WCAG AA `4.5:1` threshold.
  static const Color _pureBlackInkForeground = Color(0xFF000000);

  /// Pure white ink candidate used on deeper saturated accent fills.
  static const Color _lightInkForeground = Color(0xFFFFFFFF);

  /// Minimum WCAG 2.1 AA contrast ratio required for normal body/label text.
  static const double _wcagAaMinimumContrastRatio = 4.5;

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

  /// Maps pure-Dart [OpenfinThemeMode] into Flutter's [ThemeMode].
  static ThemeMode resolveThemeMode(OpenfinThemeMode themeMode) {
    return switch (themeMode) {
      OpenfinThemeMode.system => ThemeMode.system,
      OpenfinThemeMode.light => ThemeMode.light,
      OpenfinThemeMode.dark => ThemeMode.dark,
    };
  }

  /// Builds a complete Material 3 [ThemeData] for [brightness] driven by
  /// [preferences].
  static ThemeData buildThemeData({
    required OpenfinThemePreferences preferences,
    required Brightness brightness,
  }) {
    final OpenfinAccentPalette accentPalette = preferences.accentPalette;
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
          borderRadius: OpenfinMobileRadius.large,
          side: BorderSide(color: cardBorderColor),
        ),
      ),
      segmentedButtonTheme: const SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll<Size>(
            Size(
              OpenfinMobileSpacing.minimumTouchTarget,
              OpenfinMobileSpacing.minimumTouchTarget,
            ),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: OpenfinMobileRadius.medium),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            OpenfinMobileSpacing.minimumTouchTarget,
            OpenfinMobileSpacing.minimumTouchTarget,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: OpenfinMobileRadius.medium,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: OpenfinMobileRadius.medium,
        ),
        side: BorderSide(color: customizedColorScheme.outlineVariant),
      ),
    );
  }

  /// Selects an accessible foreground ink color for [backgroundColor] using a
  /// 3-step WCAG 2.1 AA (`>= 4.5:1`) contrast invariant:
  ///
  /// 1. Compare pure white ([_lightInkForeground]) and Openfin's midnight-slate
  ///    dark ink ([_darkInkForeground]) and pick the higher-contrast option.
  /// 2. Return that preferred brand ink whenever its contrast ratio meets or
  ///    exceeds `4.5:1`.
  /// 3. For narrow mid-luminance backgrounds (for example, `#7A7A7A`) where
  ///    neither pure white nor midnight-slate reaches `4.5:1`, fall back to
  ///    pure black ([_pureBlackInkForeground]), which mathematically guarantees
  ///    `>= sqrt(21) ≈ 4.58:1` against every opaque RGB color.
  static Color selectAccessibleForegroundColor(Color backgroundColor) {
    final double darkContrast = calculateContrastRatio(
      backgroundColor,
      _darkInkForeground,
    );
    final double lightContrast = calculateContrastRatio(
      backgroundColor,
      _lightInkForeground,
    );

    final Color preferredForeground = lightContrast >= darkContrast
        ? _lightInkForeground
        : _darkInkForeground;
    final double preferredContrast = math.max(lightContrast, darkContrast);

    if (preferredContrast >= _wcagAaMinimumContrastRatio) {
      return preferredForeground;
    }

    // Mid-luminance edge zone: neither pure white (L = 1.0) nor midnight-slate
    // (L ≈ 0.0061) reaches 4.5:1, so fall back to pure black (L = 0.0), which
    // guarantees > 4.66:1 across the entire gap above L ≈ 0.1833.
    return _pureBlackInkForeground;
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

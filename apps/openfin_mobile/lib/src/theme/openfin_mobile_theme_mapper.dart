import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Thin composition-root mapper bridging pure-Dart `openfin_core` appearance
/// models into `openfin_design_system` Flutter types so `openfin_design_system`
/// remains completely independent of `openfin_core`.
abstract final class OpenfinMobileThemeMapper {
  /// Maps pure-Dart [OpenfinThemeMode] into Flutter's [ThemeMode].
  static ThemeMode toFlutterThemeMode(OpenfinThemeMode themeMode) {
    return switch (themeMode) {
      OpenfinThemeMode.system => ThemeMode.system,
      OpenfinThemeMode.light => ThemeMode.light,
      OpenfinThemeMode.dark => ThemeMode.dark,
    };
  }

  /// Converts pure-Dart [OpenfinThemePreferences] into an
  /// [OpenfinThemeConfiguration] consumed by [OpenfinThemeBuilder].
  static OpenfinThemeConfiguration toDesignSystemConfiguration(
    OpenfinThemePreferences preferences,
  ) {
    final OpenfinAccentPalette palette = preferences.accentPalette;
    return OpenfinThemeConfiguration(
      accentColors: OpenfinAccentColors(
        primary: Color(palette.primaryColorValue),
        secondary: Color(palette.secondaryColorValue),
        tertiary: Color(palette.tertiaryColorValue),
      ),
      reducedTransparency: preferences.reducedTransparency,
    );
  }

  /// Convenience helper building Light or Dark [ThemeData] directly from
  /// [preferences] via [OpenfinThemeBuilder].
  static ThemeData buildThemeData({
    required OpenfinThemePreferences preferences,
    required Brightness brightness,
  }) {
    return OpenfinThemeBuilder.buildThemeData(
      configuration: toDesignSystemConfiguration(preferences),
      brightness: brightness,
    );
  }
}

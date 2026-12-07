import 'package:meta/meta.dart';

import 'openfin_accent_palette.dart';
import 'openfin_theme_mode.dart';

/// Immutable root domain entity combining Openfin's active [themeMode],
/// 3-role configurable [accentPalette], and [reducedTransparency] accessibility
/// preference.
@immutable
final class OpenfinThemePreferences {
  /// Creates an [OpenfinThemePreferences] instance.
  ///
  /// [reducedTransparency] defaults to `false` so Liquid Glass translucency is
  /// active unless explicitly disabled by the user or overridden by host OS
  /// accessibility settings.
  const OpenfinThemePreferences({
    required this.themeMode,
    required this.accentPalette,
    this.reducedTransparency = false,
  });

  /// Default Openfin appearance preferences (**System** mode, Openfin Crimson
  /// 3-role accent palette, and Reduced Transparency disabled).
  static const OpenfinThemePreferences defaultPreferences =
      OpenfinThemePreferences(
        themeMode: OpenfinThemeMode.system,
        accentPalette: OpenfinAccentPalette.defaultPalette,
      );

  /// Active brightness preference (`system`, `light`, or `dark`).
  final OpenfinThemeMode themeMode;

  /// Active 3-role opaque ARGB accent palette.
  final OpenfinAccentPalette accentPalette;

  /// Whether user-level Reduced Transparency mode is enabled (`true` replaces
  /// blurred Glass surfaces with high-contrast opaque surfaces).
  final bool reducedTransparency;

  /// Returns `true` when [themeMode], [accentPalette], and
  /// [reducedTransparency] all match [defaultPreferences].
  bool get isDefault => this == defaultPreferences;

  /// Returns a copy of these preferences with any supplied fields replaced.
  OpenfinThemePreferences copyWith({
    OpenfinThemeMode? themeMode,
    OpenfinAccentPalette? accentPalette,
    bool? reducedTransparency,
  }) {
    return OpenfinThemePreferences(
      themeMode: themeMode ?? this.themeMode,
      accentPalette: accentPalette ?? this.accentPalette,
      reducedTransparency: reducedTransparency ?? this.reducedTransparency,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OpenfinThemePreferences &&
        other.themeMode == themeMode &&
        other.accentPalette == accentPalette &&
        other.reducedTransparency == reducedTransparency;
  }

  @override
  int get hashCode =>
      Object.hash(themeMode, accentPalette, reducedTransparency);

  @override
  String toString() {
    return 'OpenfinThemePreferences('
        'themeMode: $themeMode, '
        'accentPalette: $accentPalette, '
        'reducedTransparency: $reducedTransparency'
        ')';
  }
}

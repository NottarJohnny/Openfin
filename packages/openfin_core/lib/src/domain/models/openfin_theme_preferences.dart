import 'package:meta/meta.dart';

import 'openfin_accent_palette.dart';
import 'openfin_theme_mode.dart';

/// Immutable root domain entity combining Openfin's active [themeMode] and
/// 3-role configurable [accentPalette].
@immutable
final class OpenfinThemePreferences {
  /// Creates a [OpenfinThemePreferences] instance.
  const OpenfinThemePreferences({
    required this.themeMode,
    required this.accentPalette,
  });

  /// Default Openfin appearance preferences (**System** mode + Openfin Crimson
  /// 3-role accent palette).
  static const OpenfinThemePreferences defaultPreferences =
      OpenfinThemePreferences(
        themeMode: OpenfinThemeMode.system,
        accentPalette: OpenfinAccentPalette.defaultPalette,
      );

  /// Active brightness preference (`system`, `light`, or `dark`).
  final OpenfinThemeMode themeMode;

  /// Active 3-role opaque ARGB accent palette.
  final OpenfinAccentPalette accentPalette;

  /// Returns `true` when both [themeMode] and [accentPalette] match
  /// [defaultPreferences].
  bool get isDefault => this == defaultPreferences;

  /// Returns a copy of these preferences with any supplied fields replaced.
  OpenfinThemePreferences copyWith({
    OpenfinThemeMode? themeMode,
    OpenfinAccentPalette? accentPalette,
  }) {
    return OpenfinThemePreferences(
      themeMode: themeMode ?? this.themeMode,
      accentPalette: accentPalette ?? this.accentPalette,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OpenfinThemePreferences &&
        other.themeMode == themeMode &&
        other.accentPalette == accentPalette;
  }

  @override
  int get hashCode => Object.hash(themeMode, accentPalette);

  @override
  String toString() {
    return 'OpenfinThemePreferences('
        'themeMode: $themeMode, '
        'accentPalette: $accentPalette'
        ')';
  }
}

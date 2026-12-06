import 'package:meta/meta.dart';

import 'playfin_accent_palette.dart';
import 'playfin_theme_mode.dart';

/// Immutable root domain entity combining Playfin's active [themeMode] and
/// 3-role configurable [accentPalette].
@immutable
final class PlayfinThemePreferences {
  /// Creates a [PlayfinThemePreferences] instance.
  const PlayfinThemePreferences({
    required this.themeMode,
    required this.accentPalette,
  });

  /// Default Playfin appearance preferences (**System** mode + Playfin Crimson
  /// 3-role accent palette).
  static const PlayfinThemePreferences defaultPreferences =
      PlayfinThemePreferences(
        themeMode: PlayfinThemeMode.system,
        accentPalette: PlayfinAccentPalette.defaultPalette,
      );

  /// Active brightness preference (`system`, `light`, or `dark`).
  final PlayfinThemeMode themeMode;

  /// Active 3-role opaque ARGB accent palette.
  final PlayfinAccentPalette accentPalette;

  /// Returns `true` when both [themeMode] and [accentPalette] match
  /// [defaultPreferences].
  bool get isDefault => this == defaultPreferences;

  /// Returns a copy of these preferences with any supplied fields replaced.
  PlayfinThemePreferences copyWith({
    PlayfinThemeMode? themeMode,
    PlayfinAccentPalette? accentPalette,
  }) {
    return PlayfinThemePreferences(
      themeMode: themeMode ?? this.themeMode,
      accentPalette: accentPalette ?? this.accentPalette,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayfinThemePreferences &&
        other.themeMode == themeMode &&
        other.accentPalette == accentPalette;
  }

  @override
  int get hashCode => Object.hash(themeMode, accentPalette);

  @override
  String toString() {
    return 'PlayfinThemePreferences('
        'themeMode: $themeMode, '
        'accentPalette: $accentPalette'
        ')';
  }
}

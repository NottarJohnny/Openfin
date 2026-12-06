import 'package:meta/meta.dart';

import 'playfin_accent_role.dart';

/// Immutable pure-Dart representation of Playfin's 3-role configurable accent
/// color palette (**Primary**, **Secondary**, **Tertiary**).
///
/// Color values are stored as 32-bit opaque ARGB integers (`0xFFRRGGBB`) so
/// `playfin_core` stays free of Flutter / `dart:ui` dependencies.
@immutable
final class PlayfinAccentPalette {
  /// Creates a [PlayfinAccentPalette] with explicit opaque ARGB integers for
  /// all three semantic roles.
  const PlayfinAccentPalette({
    required this.primaryColorValue,
    required this.secondaryColorValue,
    required this.tertiaryColorValue,
  });

  /// Default Playfin Crimson primary accent color (Playfin Ruby Crimson
  /// `#C81D25`).
  static const int defaultPrimaryColorValue = 0xFFC81D25;

  /// Default Playfin Crimson secondary accent color (Deep Wine `#8C1D40`).
  static const int defaultSecondaryColorValue = 0xFF8C1D40;

  /// Default Playfin Crimson tertiary accent color (Warm Coral Ember
  /// `#E07A5F`).
  static const int defaultTertiaryColorValue = 0xFFE07A5F;

  /// Playfin's default out-of-the-box 3-role accent palette (Playfin Crimson).
  static const PlayfinAccentPalette defaultPalette = PlayfinAccentPalette(
    primaryColorValue: defaultPrimaryColorValue,
    secondaryColorValue: defaultSecondaryColorValue,
    tertiaryColorValue: defaultTertiaryColorValue,
  );

  /// 32-bit opaque ARGB value for [PlayfinAccentRole.primary].
  final int primaryColorValue;

  /// 32-bit opaque ARGB value for [PlayfinAccentRole.secondary].
  final int secondaryColorValue;

  /// 32-bit opaque ARGB value for [PlayfinAccentRole.tertiary].
  final int tertiaryColorValue;

  /// Returns the opaque ARGB integer currently assigned to [role].
  int colorValueForRole(PlayfinAccentRole role) {
    return switch (role) {
      PlayfinAccentRole.primary => primaryColorValue,
      PlayfinAccentRole.secondary => secondaryColorValue,
      PlayfinAccentRole.tertiary => tertiaryColorValue,
    };
  }

  /// Returns a copy of this palette with any provided accent role values
  /// replaced.
  PlayfinAccentPalette copyWith({
    int? primaryColorValue,
    int? secondaryColorValue,
    int? tertiaryColorValue,
  }) {
    return PlayfinAccentPalette(
      primaryColorValue: primaryColorValue ?? this.primaryColorValue,
      secondaryColorValue: secondaryColorValue ?? this.secondaryColorValue,
      tertiaryColorValue: tertiaryColorValue ?? this.tertiaryColorValue,
    );
  }

  /// Returns a copy of this palette with only the specified [role] updated to
  /// [colorValue], leaving the remaining two roles unchanged.
  PlayfinAccentPalette copyWithRole({
    required PlayfinAccentRole role,
    required int colorValue,
  }) {
    return switch (role) {
      PlayfinAccentRole.primary => copyWith(primaryColorValue: colorValue),
      PlayfinAccentRole.secondary => copyWith(secondaryColorValue: colorValue),
      PlayfinAccentRole.tertiary => copyWith(tertiaryColorValue: colorValue),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayfinAccentPalette &&
        other.primaryColorValue == primaryColorValue &&
        other.secondaryColorValue == secondaryColorValue &&
        other.tertiaryColorValue == tertiaryColorValue;
  }

  @override
  int get hashCode =>
      Object.hash(primaryColorValue, secondaryColorValue, tertiaryColorValue);

  @override
  String toString() {
    return 'PlayfinAccentPalette('
        'primaryColorValue: $primaryColorValue, '
        'secondaryColorValue: $secondaryColorValue, '
        'tertiaryColorValue: $tertiaryColorValue'
        ')';
  }
}

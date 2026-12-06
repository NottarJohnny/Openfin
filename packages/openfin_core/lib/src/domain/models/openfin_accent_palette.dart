import 'package:meta/meta.dart';

import 'openfin_accent_role.dart';

/// Immutable pure-Dart representation of Openfin's 3-role configurable accent
/// color palette (**Primary**, **Secondary**, **Tertiary**).
///
/// Color values are stored as 32-bit opaque ARGB integers (`0xFFRRGGBB`) so
/// `openfin_core` stays free of Flutter / `dart:ui` dependencies.
@immutable
final class OpenfinAccentPalette {
  /// Creates a [OpenfinAccentPalette] with explicit opaque ARGB integers for
  /// all three semantic roles.
  const OpenfinAccentPalette({
    required this.primaryColorValue,
    required this.secondaryColorValue,
    required this.tertiaryColorValue,
  });

  /// Default Openfin Crimson primary accent color (Openfin Ruby Crimson
  /// `#C81D25`).
  static const int defaultPrimaryColorValue = 0xFFC81D25;

  /// Default Openfin Crimson secondary accent color (Deep Wine `#8C1D40`).
  static const int defaultSecondaryColorValue = 0xFF8C1D40;

  /// Default Openfin Crimson tertiary accent color (Warm Coral Ember
  /// `#E07A5F`).
  static const int defaultTertiaryColorValue = 0xFFE07A5F;

  /// Openfin's default out-of-the-box 3-role accent palette (Openfin Crimson).
  static const OpenfinAccentPalette defaultPalette = OpenfinAccentPalette(
    primaryColorValue: defaultPrimaryColorValue,
    secondaryColorValue: defaultSecondaryColorValue,
    tertiaryColorValue: defaultTertiaryColorValue,
  );

  /// 32-bit opaque ARGB value for [OpenfinAccentRole.primary].
  final int primaryColorValue;

  /// 32-bit opaque ARGB value for [OpenfinAccentRole.secondary].
  final int secondaryColorValue;

  /// 32-bit opaque ARGB value for [OpenfinAccentRole.tertiary].
  final int tertiaryColorValue;

  /// Returns the opaque ARGB integer currently assigned to [role].
  int colorValueForRole(OpenfinAccentRole role) {
    return switch (role) {
      OpenfinAccentRole.primary => primaryColorValue,
      OpenfinAccentRole.secondary => secondaryColorValue,
      OpenfinAccentRole.tertiary => tertiaryColorValue,
    };
  }

  /// Returns a copy of this palette with any provided accent role values
  /// replaced.
  OpenfinAccentPalette copyWith({
    int? primaryColorValue,
    int? secondaryColorValue,
    int? tertiaryColorValue,
  }) {
    return OpenfinAccentPalette(
      primaryColorValue: primaryColorValue ?? this.primaryColorValue,
      secondaryColorValue: secondaryColorValue ?? this.secondaryColorValue,
      tertiaryColorValue: tertiaryColorValue ?? this.tertiaryColorValue,
    );
  }

  /// Returns a copy of this palette with only the specified [role] updated to
  /// [colorValue], leaving the remaining two roles unchanged.
  OpenfinAccentPalette copyWithRole({
    required OpenfinAccentRole role,
    required int colorValue,
  }) {
    return switch (role) {
      OpenfinAccentRole.primary => copyWith(primaryColorValue: colorValue),
      OpenfinAccentRole.secondary => copyWith(secondaryColorValue: colorValue),
      OpenfinAccentRole.tertiary => copyWith(tertiaryColorValue: colorValue),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OpenfinAccentPalette &&
        other.primaryColorValue == primaryColorValue &&
        other.secondaryColorValue == secondaryColorValue &&
        other.tertiaryColorValue == tertiaryColorValue;
  }

  @override
  int get hashCode =>
      Object.hash(primaryColorValue, secondaryColorValue, tertiaryColorValue);

  @override
  String toString() {
    return 'OpenfinAccentPalette('
        'primaryColorValue: $primaryColorValue, '
        'secondaryColorValue: $secondaryColorValue, '
        'tertiaryColorValue: $tertiaryColorValue'
        ')';
  }
}

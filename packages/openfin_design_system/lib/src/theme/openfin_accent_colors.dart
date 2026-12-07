import 'package:material_ui/material_ui.dart';

/// Immutable Flutter [Color] representation of Openfin's 3-role configurable
/// accent palette (**Primary**, **Secondary**, **Tertiary**).
///
/// Defaults mirror the Openfin Crimson brand palette (`#C81D25`, `#8C1D40`,
/// `#E07A5F`) without depending on `openfin_core`.
@immutable
final class OpenfinAccentColors {
  /// Creates an [OpenfinAccentColors] container.
  const OpenfinAccentColors({
    required this.primary,
    required this.secondary,
    required this.tertiary,
  });

  /// Default Openfin Crimson 3-role accent palette.
  static const OpenfinAccentColors defaultColors = OpenfinAccentColors(
    primary: Color(0xFFC81D25),
    secondary: Color(0xFF8C1D40),
    tertiary: Color(0xFFE07A5F),
  );

  /// Primary semantic accent color driving primary CTAs, active dock pills,
  /// and primary ambient glow.
  final Color primary;

  /// Secondary semantic accent color driving supporting chips, badges, and
  /// secondary ambient glow.
  final Color secondary;

  /// Tertiary semantic accent color driving highlight accents and subtle warm
  /// ambient balancing glow.
  final Color tertiary;

  /// Returns a copy with any supplied color roles replaced.
  OpenfinAccentColors copyWith({
    Color? primary,
    Color? secondary,
    Color? tertiary,
  }) {
    return OpenfinAccentColors(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      tertiary: tertiary ?? this.tertiary,
    );
  }

  /// Linearly interpolates between two [OpenfinAccentColors] instances.
  static OpenfinAccentColors lerp(
    OpenfinAccentColors first,
    OpenfinAccentColors second,
    double factor,
  ) {
    return OpenfinAccentColors(
      primary: Color.lerp(first.primary, second.primary, factor)!,
      secondary: Color.lerp(first.secondary, second.secondary, factor)!,
      tertiary: Color.lerp(first.tertiary, second.tertiary, factor)!,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OpenfinAccentColors &&
        other.primary == primary &&
        other.secondary == secondary &&
        other.tertiary == tertiary;
  }

  @override
  int get hashCode => Object.hash(primary, secondary, tertiary);
}

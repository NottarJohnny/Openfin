import 'package:material_ui/material_ui.dart';

import 'openfin_accent_colors.dart';

/// Immutable configuration passed to `OpenfinThemeBuilder` to produce Light
/// Pearlescent and Dark Cinema Liquid Glass `ThemeData`.
@immutable
final class OpenfinThemeConfiguration {
  /// Creates an [OpenfinThemeConfiguration].
  const OpenfinThemeConfiguration({
    this.accentColors = OpenfinAccentColors.defaultColors,
    this.reducedTransparency = false,
  });

  /// Default Openfin theme configuration (Openfin Crimson + Liquid Glass blur
  /// enabled).
  static const OpenfinThemeConfiguration defaultConfiguration =
      OpenfinThemeConfiguration();

  /// Active 3-role accent palette (**Primary**, **Secondary**, **Tertiary**).
  final OpenfinAccentColors accentColors;

  /// User-configured Reduced Transparency preference (`true` disables Glass
  /// blur globally and renders high-contrast opaque frosted surfaces).
  final bool reducedTransparency;

  /// Returns a copy with any supplied fields replaced.
  OpenfinThemeConfiguration copyWith({
    OpenfinAccentColors? accentColors,
    bool? reducedTransparency,
  }) {
    return OpenfinThemeConfiguration(
      accentColors: accentColors ?? this.accentColors,
      reducedTransparency: reducedTransparency ?? this.reducedTransparency,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OpenfinThemeConfiguration &&
        other.accentColors == accentColors &&
        other.reducedTransparency == reducedTransparency;
  }

  @override
  int get hashCode => Object.hash(accentColors, reducedTransparency);
}

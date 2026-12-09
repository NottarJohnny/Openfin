/// Validates and formats 32-bit opaque ARGB color integers in pure Dart.
///
/// Openfin requires accent colors to carry full opacity (`0xFF` alpha channel)
/// so UI layers can deterministically compute WCAG AA foreground contrast
/// ratios before applying controlled translucency to glass surfaces.
abstract final class OpenfinColorValidator {
  /// Minimum valid 32-bit unsigned opaque ARGB integer (`0xFF000000`, black).
  static const int minimumOpaqueArgb = 0xFF000000;

  /// Maximum valid 32-bit unsigned opaque ARGB integer (`0xFFFFFFFF`, white).
  static const int maximumOpaqueArgb = 0xFFFFFFFF;

  /// Bitmask extracting the 24-bit RGB channels while discarding the alpha byte.
  static const int _rgbChannelMask = 0x00FFFFFF;

  /// Radix used when formatting hexadecimal color strings.
  static const int _hexadecimalRadix = 16;

  /// Expected number of hexadecimal characters for a 24-bit RGB string.
  static const int _rgbHexLength = 6;

  /// Returns `true` when [colorValue] is a valid 32-bit unsigned ARGB integer
  /// with an opaque alpha channel (`0xFF000000 <= colorValue <= 0xFFFFFFFF`).
  static bool isValidOpaqueArgb(int colorValue) {
    return colorValue >= minimumOpaqueArgb && colorValue <= maximumOpaqueArgb;
  }

  /// Formats an ARGB integer into an uppercase `#RRGGBB` hexadecimal label
  /// suitable for user-facing color badges and accessibility semantics.
  static String formatHexRgb(int colorValue) {
    final int rgbChannels = colorValue & _rgbChannelMask;
    final String paddedHex = rgbChannels
        .toRadixString(_hexadecimalRadix)
        .padLeft(_rgbHexLength, '0')
        .toUpperCase();
    return '#$paddedHex';
  }
}

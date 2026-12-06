import 'package:playfin_core/playfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('PlayfinColorValidatorTest', () {
    // Context: Standard opaque 32-bit ARGB colors including black, white, and default Playfin Crimson are checked.
    // Expected result: isValidOpaqueArgb returns true for all values in 0xFF000000..0xFFFFFFFF.
    test('isValidOpaqueArgb_opaqueColor_returnsTrue', () {
      expect(
        PlayfinColorValidator.isValidOpaqueArgb(
          PlayfinColorValidator.minimumOpaqueArgb,
        ),
        isTrue,
      );
      expect(
        PlayfinColorValidator.isValidOpaqueArgb(
          PlayfinColorValidator.maximumOpaqueArgb,
        ),
        isTrue,
      );
      expect(
        PlayfinColorValidator.isValidOpaqueArgb(
          PlayfinAccentPalette.defaultPrimaryColorValue,
        ),
        isTrue,
      );
    });

    // Context: Translucent or fully transparent ARGB integers (alpha byte below 0xFF) are checked.
    // Expected result: isValidOpaqueArgb returns false because Playfin requires fully opaque accents.
    test('isValidOpaqueArgb_transparentAlpha_returnsFalse', () {
      expect(PlayfinColorValidator.isValidOpaqueArgb(0x002563EB), isFalse);
      expect(PlayfinColorValidator.isValidOpaqueArgb(0x802563EB), isFalse);
      expect(PlayfinColorValidator.isValidOpaqueArgb(0xFEFFFFFF), isFalse);
    });

    // Context: Negative integer values are passed to opaque ARGB validation.
    // Expected result: isValidOpaqueArgb returns false.
    test('isValidOpaqueArgb_negativeValue_returnsFalse', () {
      expect(PlayfinColorValidator.isValidOpaqueArgb(-1), isFalse);
      expect(PlayfinColorValidator.isValidOpaqueArgb(-0xFF2563EB), isFalse);
    });

    // Context: Integer values exceeding the 32-bit unsigned ARGB maximum (0xFFFFFFFF) are validated.
    // Expected result: isValidOpaqueArgb returns false.
    test('isValidOpaqueArgb_overflowValue_returnsFalse', () {
      expect(PlayfinColorValidator.isValidOpaqueArgb(0x100000000), isFalse);
      expect(PlayfinColorValidator.isValidOpaqueArgb(0x1FFFFFFFF), isFalse);
    });

    // Context: Opaque ARGB integers including values with leading zero RGB digits are formatted.
    // Expected result: formatHexRgb outputs a zero-padded uppercase #RRGGBB hexadecimal string.
    test('formatHexRgb_validArgbValues_returnsUppercasePaddedHex', () {
      expect(PlayfinColorValidator.formatHexRgb(0xFF000A1B), '#000A1B');
      expect(
        PlayfinColorValidator.formatHexRgb(
          PlayfinAccentPalette.defaultPrimaryColorValue,
        ),
        '#C81D25',
      );
    });
  });
}

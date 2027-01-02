import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('ConstantTimeStringComparatorTest', () {
    // Context: Two identical 256-bit hex capability tokens, empty strings, and multi-byte UTF-8 strings are compared.
    // Expected result: ConstantTimeStringComparator.equals returns true for all identical pairs.
    test('equals_matchingTokens_returnsTrue', () {
      const String token =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

      expect(ConstantTimeStringComparator.equals(token, token), isTrue);
      expect(ConstantTimeStringComparator.equals('', ''), isTrue);
      expect(
        ConstantTimeStringComparator.equals('jeton-sécurisé', 'jeton-sécurisé'),
        isTrue,
      );
    });

    // Context: Pairs differing at the first byte, last byte, casing, length, or empty-vs-non-empty are compared.
    // Expected result: ConstantTimeStringComparator.equals returns false for every non-matching pair.
    test('equals_differentTokensOrLengths_returnsFalse', () {
      const String baselineToken =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      const String firstCharDifferent =
          'f123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      const String lastCharDifferent =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcde0';
      const String shorterToken =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcde';

      expect(
        ConstantTimeStringComparator.equals(baselineToken, firstCharDifferent),
        isFalse,
      );
      expect(
        ConstantTimeStringComparator.equals(baselineToken, lastCharDifferent),
        isFalse,
      );
      expect(
        ConstantTimeStringComparator.equals(baselineToken, shorterToken),
        isFalse,
      );
      expect(
        ConstantTimeStringComparator.equals(
          baselineToken,
          baselineToken.toUpperCase(),
        ),
        isFalse,
      );
      expect(ConstantTimeStringComparator.equals(baselineToken, ''), isFalse);
      expect(ConstantTimeStringComparator.equals('', baselineToken), isFalse);
    });
  });
}

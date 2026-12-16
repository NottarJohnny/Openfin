import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

void main() {
  group('ConstantTimeTokenComparatorTest', () {
    const String valid256BitToken =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

    // Context: Candidate capability tokens are compared against an expected 256-bit hex token across exact matches, single-char diffs, length diffs, and empty tokens.
    // Expected result: Returns true strictly when both tokens are non-empty and byte-identical, and false otherwise.
    test('equals_matchingAndMismatchingTokens_verifiesAccurately', () {
      expect(
        ConstantTimeTokenComparator.equals(valid256BitToken, valid256BitToken),
        isTrue,
      );

      expect(
        ConstantTimeTokenComparator.equals(
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdee',
          valid256BitToken,
        ),
        isFalse,
      );
      expect(
        ConstantTimeTokenComparator.equals(
          '0123456789abcdef',
          valid256BitToken,
        ),
        isFalse,
      );
      expect(
        ConstantTimeTokenComparator.equals(
          '${valid256BitToken}00',
          valid256BitToken,
        ),
        isFalse,
      );
      expect(ConstantTimeTokenComparator.equals('', valid256BitToken), isFalse);
      expect(ConstantTimeTokenComparator.equals('', ''), isFalse);
    });
  });
}

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('IpCidrBlockTest', () {
    // Context: IPv4 /12 and IPv6 /64 CIDR blocks are evaluated against in-subnet, out-of-subnet, and cross-family IP byte arrays.
    // Expected result: Bitwise prefix matching honors partial-octet masks, rejects cross-family addresses, and protects addressBytes immutability.
    test('containsAddress_ipv4AndIpv6PrefixBoundaries_matchesCorrectly', () {
      final IpCidrBlock rfc1918Block = IpCidrValidator.tryParseCidr(
        '172.16.0.0/12',
      )!;
      expect(rfc1918Block.isIpv4, isTrue);
      expect(rfc1918Block.isIpv6, isFalse);
      expect(rfc1918Block.isWildcardDefaultRoute, isFalse);
      expect(rfc1918Block.toString(), '172.16.0.0/12');
      expect(() => rfc1918Block.addressBytes.add(1), throwsUnsupportedError);

      expect(rfc1918Block.containsAddress(const <int>[172, 16, 0, 1]), isTrue);
      expect(
        rfc1918Block.containsAddress(const <int>[172, 31, 255, 254]),
        isTrue,
      );
      expect(rfc1918Block.containsAddress(const <int>[172, 32, 0, 1]), isFalse);

      final IpCidrBlock ipv6Block = IpCidrValidator.tryParseCidr(
        'fd42:42:42::/64',
      )!;
      expect(ipv6Block.isIpv6, isTrue);
      expect(ipv6Block.isIpv4, isFalse);
      expect(
        ipv6Block.containsAddress(
          IpCidrValidator.tryParseIpAddressBytes('fd42:42:42::2')!,
        ),
        isTrue,
      );
      expect(
        ipv6Block.containsAddress(
          IpCidrValidator.tryParseIpAddressBytes('fd42:42:43::2')!,
        ),
        isFalse,
      );
      expect(ipv6Block.containsAddress(const <int>[10, 8, 0, 2]), isFalse);
    });

    // Context: Full-tunnel default routes 0.0.0.0/0 and ::/0 are parsed and checked for wildcard classification and value equality.
    // Expected result: Both blocks report isWildcardDefaultRoute true, match same-family addresses, and compare equal by value.
    test(
      'isWildcardDefaultRoute_zeroPrefixBlocks_identifiesWildcardAndEquality',
      () {
        final IpCidrBlock ipv4Wildcard = IpCidrValidator.tryParseCidr(
          '0.0.0.0/0',
        )!;
        final IpCidrBlock ipv4WildcardCopy = IpCidrValidator.tryParseCidr(
          ' 0.0.0.0/0 ',
        )!;
        final IpCidrBlock ipv6Wildcard = IpCidrValidator.tryParseCidr('::/0')!;

        expect(ipv4Wildcard.isWildcardDefaultRoute, isTrue);
        expect(ipv6Wildcard.isWildcardDefaultRoute, isTrue);
        expect(ipv4Wildcard, ipv4WildcardCopy);
        expect(ipv4Wildcard.hashCode, ipv4WildcardCopy.hashCode);
        expect(
          ipv4Wildcard.containsAddress(const <int>[203, 0, 113, 10]),
          isTrue,
        );
      },
    );
  });
}

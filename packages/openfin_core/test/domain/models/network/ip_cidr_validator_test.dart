import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('IpCidrValidatorTest', () {
    // Context: Valid IPv4 and IPv6 CIDR strings and comma-separated lists are parsed alongside out-of-range or malformed CIDRs.
    // Expected result: Valid CIDRs produce normalized IpCidrBlock values, while out-of-bounds prefixes or malformed strings return null.
    test('tryParseCidr_validIpv4AndIpv6_returnsIpCidrBlock', () {
      final IpCidrBlock? ipv4Block = IpCidrValidator.tryParseCidr(
        ' 10.8.0.2/32 ',
      );
      final IpCidrBlock? ipv6Block = IpCidrValidator.tryParseCidr(
        'FD42:42:42::2/64',
      );

      expect(ipv4Block?.canonicalText, '10.8.0.2/32');
      expect(ipv4Block?.prefixLength, 32);
      expect(ipv6Block?.canonicalText, 'fd42:42:42::2/64');
      expect(ipv6Block?.prefixLength, 64);

      final List<String> tokens = IpCidrValidator.splitCommaSeparatedTokens(
        ' 10.8.0.0/24, , fd42:42:42::/64 ',
      );
      expect(tokens, const <String>['10.8.0.0/24', 'fd42:42:42::/64']);
      expect(IpCidrValidator.tryParseCidrList(tokens), hasLength(2));

      for (final String invalidCidr in <String>[
        '',
        '10.8.0.1',
        '10.8.0.1/33',
        '10.8.0.1/-1',
        '10.8.0.999/24',
        'fd42::1/129',
        'fd42::1/abc',
      ]) {
        expect(
          IpCidrValidator.tryParseCidr(invalidCidr),
          isNull,
          reason: invalidCidr,
        );
      }
      expect(IpCidrValidator.tryParseCidrList(const <String>[]), isNull);
    });

    // Context: RFC 1918, CGNAT, IPv6 ULA, explicit non-wildcard AllowedIPs, and internal tunnel-DNS hostnames are checked for VPN cleartext HTTP eligibility.
    // Expected result: Every private subnet, narrow AllowedIPs match, and internal tunnel-DNS hostname returns true.
    test('isAllowedPrivateOrVpnCleartextHost_rfc1918CgnatUla_returnsTrue', () {
      final List<IpCidrBlock> explicitAllowedBlocks = <IpCidrBlock>[
        IpCidrValidator.tryParseCidr('198.51.100.0/24')!,
      ];

      const List<String> allowedHosts = <String>[
        '10.8.0.1',
        '172.16.12.4',
        '172.31.255.10',
        '192.168.1.50',
        '100.64.0.10',
        '100.127.255.1',
        '[fd42:42:42::1]',
        'fc00::10',
        '198.51.100.42',
        'jellyfin',
        'jellyfin.lan',
        'seerr.internal',
        'media.home.arpa',
        'nas.vpn',
      ];

      for (final String allowedHost in allowedHosts) {
        expect(
          IpCidrValidator.isAllowedPrivateOrVpnCleartextHost(
            allowedHost,
            allowedIpBlocks: explicitAllowedBlocks,
          ),
          isTrue,
          reason: allowedHost,
        );
      }
    });

    // Context: Public internet IPs, public DNS domains, loopback literals, and wildcard 0.0.0.0/0 or ::/0 AllowedIPs are checked for VPN cleartext HTTP.
    // Expected result: Every public target, loopback host, and wildcard-only AllowedIPs match returns false.
    test(
      'isAllowedPrivateOrVpnCleartextHost_publicIpOrWildcardAllowedIps_returnsFalse',
      () {
        final List<IpCidrBlock> wildcardAllowedBlocks = <IpCidrBlock>[
          IpCidrValidator.tryParseCidr('0.0.0.0/0')!,
          IpCidrValidator.tryParseCidr('::/0')!,
        ];

        const List<String> disallowedHosts = <String>[
          '',
          '8.8.8.8',
          '203.0.113.10',
          '100.128.0.1',
          '172.32.0.1',
          '[2001:db8::1]',
          '127.0.0.1',
          '[::1]',
          '[::ffff:127.0.0.1]',
          'localhost',
          'api.localhost',
          'jellyfin.example.com',
          '10.8.0.999',
        ];

        for (final String disallowedHost in disallowedHosts) {
          expect(
            IpCidrValidator.isAllowedPrivateOrVpnCleartextHost(
              disallowedHost,
              allowedIpBlocks: wildcardAllowedBlocks,
            ),
            isFalse,
            reason: disallowedHost,
          );
        }
      },
    );

    // Context: Private RFC 1918 IPv4 addresses across 10.0.0.0/8, 172.16.0.0/12, and 192.168.0.0/16 boundaries.
    // Expected result: isRfc1918Ipv4Address returns true for every valid RFC 1918 IPv4 literal.
    test('isRfc1918Ipv4Address_rfc1918Ranges_returnsTrue', () {
      const List<String> rfc1918Addresses = <String>[
        '10.0.0.1',
        '10.255.255.254',
        '172.16.0.1',
        '172.24.10.5',
        '172.31.255.254',
        '192.168.0.1',
        '192.168.1.42',
        '192.168.255.254',
      ];

      for (final String address in rfc1918Addresses) {
        expect(
          IpCidrValidator.isRfc1918Ipv4Address(address),
          isTrue,
          reason: address,
        );
      }
    });

    // Context: Public IPv4s, loopback, wildcard 0.0.0.0, link-local, CGNAT, out-of-range 172.x, IPv6 literals, and hostnames.
    // Expected result: isRfc1918Ipv4Address returns false for every non-RFC 1918 input.
    test('isRfc1918Ipv4Address_publicLoopbackCgnatIpv6_returnsFalse', () {
      const List<String> nonRfc1918Addresses = <String>[
        '',
        '0.0.0.0',
        '127.0.0.1',
        '169.254.1.10',
        '100.64.0.1',
        '100.127.255.254',
        '172.15.255.254',
        '172.32.0.1',
        '8.8.8.8',
        '203.0.113.10',
        '::1',
        'fd00::1',
        '[fd42::1]',
        'jellyfin.lan',
      ];

      for (final String address in nonRfc1918Addresses) {
        expect(
          IpCidrValidator.isRfc1918Ipv4Address(address),
          isFalse,
          reason: address,
        );
      }
    });
  });
}

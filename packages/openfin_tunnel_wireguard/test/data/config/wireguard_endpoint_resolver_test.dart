import 'dart:io';

import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

void main() {
  group('WireguardEndpointResolverTest', () {
    // Context: Endpoint already uses a numeric IPv4 or bracketed IPv6 literal.
    // Expected result: Returns the canonical numeric ip:port / [ipv6]:port without invoking DNS lookup.
    test(
      'resolveNumericEndpoint_literalIpv4AndIpv6_skipsDnsAndReturnsNumericEndpoint',
      () async {
        int lookupCallCount = 0;
        final WireguardEndpointResolver resolver = WireguardEndpointResolver(
          dnsLookup: (String host) async {
            lookupCallCount++;
            return const <InternetAddress>[];
          },
        );

        final ObjectResult<String> ipv4Result = await resolver
            .resolveNumericEndpoint('203.0.113.10:51820');
        final ObjectResult<String> ipv6Result = await resolver
            .resolveNumericEndpoint('[2001:db8::42]:51820');

        expect(ipv4Result.isSuccess, isTrue);
        expect(ipv4Result.data, '203.0.113.10:51820');
        expect(ipv6Result.isSuccess, isTrue);
        expect(ipv6Result.data, '[2001:db8::42]:51820');
        expect(lookupCallCount, 0);
      },
    );

    // Context: Endpoint uses a domain name resolving to both IPv6 and IPv4 records.
    // Expected result: Resolves via DNS and prefers IPv4 for broad UDP NAT compatibility, falling back to bracketed IPv6 when IPv6-only.
    test(
      'resolveNumericEndpoint_domainHostname_prefersIpv4AndSupportsIpv6Fallback',
      () async {
        final WireguardEndpointResolver dualStackResolver =
            WireguardEndpointResolver(
              dnsLookup: (String host) async => <InternetAddress>[
                InternetAddress('2001:db8::99'),
                InternetAddress('198.51.100.7'),
              ],
            );
        final WireguardEndpointResolver ipv6OnlyResolver =
            WireguardEndpointResolver(
              dnsLookup: (String host) async => <InternetAddress>[
                InternetAddress('2001:db8::99'),
              ],
            );

        final ObjectResult<String> dualStackResult = await dualStackResolver
            .resolveNumericEndpoint('vpn.example.com:51820');
        final ObjectResult<String> ipv6OnlyResult = await ipv6OnlyResolver
            .resolveNumericEndpoint('vpn6.example.com:51820');

        expect(dualStackResult.isSuccess, isTrue);
        expect(dualStackResult.data, '198.51.100.7:51820');
        expect(ipv6OnlyResult.isSuccess, isTrue);
        expect(ipv6OnlyResult.data, '[2001:db8::99]:51820');
      },
    );

    // Context: DNS lookup throws a SocketException when offline or domain is unresolvable.
    // Expected result: Returns ResultStatus.offline with wireguardTunnelConnectionFailed.
    test(
      'resolveNumericEndpoint_dnsLookupFailure_returnsOfflineTunnelConnectionError',
      () async {
        final WireguardEndpointResolver failingResolver =
            WireguardEndpointResolver(
              dnsLookup: (String host) async =>
                  throw const SocketException('Failed host lookup'),
            );

        final ObjectResult<String> failureResult = await failingResolver
            .resolveNumericEndpoint('unreachable.invalid:51820');

        expect(failureResult.isFailure, isTrue);
        expect(failureResult.status, ResultStatus.offline);
        expect(
          failureResult.error?.code,
          OpenfinErrorCodes.wireguardTunnelConnectionFailed,
        );
      },
    );

    // Context: A dual-stack DDNS hostname resolves to interleaved IPv6 and IPv4 records containing duplicates.
    // Expected result: resolveCandidateEndpoints returns deduplicated IPv4-first candidates followed by bracketed IPv6 candidates preserving relative order.
    test(
      'resolveCandidateEndpoints_dualStackWithDuplicates_returnsOrderedDeduplicatedIpv4FirstList',
      () async {
        final WireguardEndpointResolver resolver = WireguardEndpointResolver(
          dnsLookup: (String host) async => <InternetAddress>[
            InternetAddress('2001:db8::10'),
            InternetAddress('198.51.100.20'),
            InternetAddress('2001:db8::10'),
            InternetAddress('203.0.113.30'),
            InternetAddress('198.51.100.20'),
            InternetAddress('2001:db8::40'),
          ],
        );

        final CollectionResult<String> candidatesResult = await resolver
            .resolveCandidateEndpoints('ddns.example.com:51820');

        expect(candidatesResult.isSuccess, isTrue);
        expect(candidatesResult.items, <String>[
          '198.51.100.20:51820',
          '203.0.113.30:51820',
          '[2001:db8::10]:51820',
          '[2001:db8::40]:51820',
        ]);
      },
    );
  });
}

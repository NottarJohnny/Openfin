import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('OpenfinServerUrlValidatorTest', () {
    // Context: HTTPS server URLs across domain hosts, LAN IPs, IPv6 literals, custom ports, and reverse-proxy subpaths.
    // Expected result: Every HTTPS URL is accepted by isValidHttpsUrl.
    test('isValidHttpsUrl_httpsHostsPortsIpsAndSubpaths_returnsTrue', () {
      const List<String> validUrls = <String>[
        'https://192.168.1.20',
        'https://192.168.1.10:8443/jellyfin',
        'https://jellyfin.local:8920',
        'https://media.example.com',
        'https://media.example.com:8443',
        'https://[2001:db8::1]:8443/seerr',
      ];

      for (final String validUrl in validUrls) {
        expect(
          OpenfinServerUrlValidator.isValidHttpsUrl(validUrl),
          isTrue,
          reason: validUrl,
        );
      }
    });

    // Context: Cleartext HTTP URLs on LAN IP addresses, localhost, mDNS hosts, and public domains.
    // Expected result: Every cleartext HTTP URL is strictly rejected by both isValidHttpsUrl and tryNormalizeBaseUrl.
    test('isValidHttpsUrl_cleartextHttpUrls_returnsFalseAndNull', () {
      const List<String> cleartextHttpUrls = <String>[
        'http://192.168.1.10:8096',
        'http://localhost:5055',
        'http://jellyfin.local:8096/jellyfin',
        'http://media.example.com',
        'HTTP://media.example.com',
      ];

      for (final String cleartextUrl in cleartextHttpUrls) {
        expect(
          OpenfinServerUrlValidator.isValidHttpsUrl(cleartextUrl),
          isFalse,
          reason: cleartextUrl,
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(cleartextUrl),
          isNull,
          reason: cleartextUrl,
        );
      }
    });

    // Context: Blank, whitespace-only, scheme-less, hostless, and non-HTTPS scheme inputs.
    // Expected result: Every input is rejected by isValidHttpsUrl.
    test('isValidHttpsUrl_blankOrNonHttpsScheme_returnsFalse', () {
      const List<String> invalidUrls = <String>[
        '',
        '   ',
        'jellyfin.local:8096',
        'ftp://media.example.com',
        'file:///etc/passwd',
        'javascript:alert(1)',
        'ws://media.example.com',
        'wss://media.example.com',
        'https://',
        'https:///no-host',
      ];

      for (final String invalidUrl in invalidUrls) {
        expect(
          OpenfinServerUrlValidator.isValidHttpsUrl(invalidUrl),
          isFalse,
          reason: invalidUrl,
        );
      }
    });

    // Context: URLs embedding userInfo credentials, including an empty `@` prefix.
    // Expected result: Every URL is rejected so passwords never travel inside URLs.
    test('tryNormalizeBaseUrl_embeddedUserInfo_returnsNull', () {
      const List<String> credentialUrls = <String>[
        'https://admin:secret@media.example.com',
        'https://admin@media.example.com',
        'https://@media.example.com',
      ];

      for (final String credentialUrl in credentialUrls) {
        expect(
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(credentialUrl),
          isNull,
          reason: credentialUrl,
        );
      }
    });

    // Context: URLs carrying a query string (including a bare `?`) or a fragment (including a bare `#`).
    // Expected result: Every URL is rejected.
    test('tryNormalizeBaseUrl_queryOrFragment_returnsNull', () {
      const List<String> decoratedUrls = <String>[
        'https://media.example.com?api_key=abc',
        'https://media.example.com/?',
        'https://media.example.com/jellyfin#web',
        'https://media.example.com/#',
      ];

      for (final String decoratedUrl in decoratedUrls) {
        expect(
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(decoratedUrl),
          isNull,
          reason: decoratedUrl,
        );
      }
    });

    // Context: HTTPS URLs carrying ports outside the valid TCP range (0 and above 65535).
    // Expected result: Both URLs are rejected without throwing.
    test('tryNormalizeBaseUrl_outOfRangePort_returnsNull', () {
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl('https://host.local:0'),
        isNull,
      );
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'https://host.local:70000',
        ),
        isNull,
      );
    });

    // Context: A valid URL surrounded by whitespace and trailing slashes.
    // Expected result: Whitespace is trimmed and every trailing slash is stripped.
    test(
      'tryNormalizeBaseUrl_whitespaceAndTrailingSlashes_returnsCanonicalUrl',
      () {
        expect(
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(
            '  https://media.example.com///  ',
          ),
          'https://media.example.com',
        );
      },
    );

    // Context: Reverse-proxy subpaths on HTTPS domains and LAN IPs combined with custom ports and trailing slashes.
    // Expected result: Host/IP, port, and subpath are preserved while trailing slashes are stripped.
    test('tryNormalizeBaseUrl_portAndSubpath_preservesSubpath', () {
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'https://media.example.com:8443/jellyfin///',
        ),
        'https://media.example.com:8443/jellyfin',
      );
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'https://192.168.1.10:8443/apps/seerr/',
        ),
        'https://192.168.1.10:8443/apps/seerr',
      );
    });

    // Context: A normalized URL is normalized a second time.
    // Expected result: Normalization is idempotent.
    test('tryNormalizeBaseUrl_alreadyNormalized_isIdempotent', () {
      final String? firstPass = OpenfinServerUrlValidator.tryNormalizeBaseUrl(
        ' https://media.example.com:8443/jellyfin/ ',
      );
      expect(firstPass, isNotNull);
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(firstPass!),
        firstPass,
      );
    });

    // Context: User enters schemeless hostnames with optional custom ports, reverse-proxy subpaths, and trailing slashes.
    // Expected result: Prepends https://, preserves ports and subpaths, and strips trailing slashes and surrounding whitespace.
    test(
      'tryNormalizeUserInputUrl_schemelessHostWithPortAndSubpath_prependsHttpsAndTrimsSlash',
      () {
        expect(
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
            'seerr.example.com',
          ),
          'https://seerr.example.com',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
            '  seerr.example.com:5055/seerr/  ',
          ),
          'https://seerr.example.com:5055/seerr',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
            '192.168.1.25:8443/apps/seerr///',
          ),
          'https://192.168.1.25:8443/apps/seerr',
        );
      },
    );

    // Context: User explicitly enters a cleartext http:// or http: server URL.
    // Expected result: Returns null without silently upgrading to https://.
    test('tryNormalizeUserInputUrl_explicitHttpScheme_returnsNull', () {
      const List<String> cleartextInputs = <String>[
        'http://seerr.example.com',
        'HTTP://seerr.example.com:5055/seerr',
        '  http://192.168.1.10:5055  ',
        'http:seerr.example.com',
      ];

      for (final String cleartextInput in cleartextInputs) {
        expect(
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(cleartextInput),
          isNull,
          reason: cleartextInput,
        );
      }
    });

    // Context: Distinguishing explicit cleartext HTTP schemes from HTTPS and schemeless inputs.
    // Expected result: Returns true for http:// and http: (case-insensitive) and false for https:// and schemeless hosts.
    test('isExplicitCleartextHttpUrl_httpScheme_returnsTrue', () {
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          'http://seerr.example.com',
        ),
        isTrue,
      );
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          '  HTTP://192.168.1.10:5055 ',
        ),
        isTrue,
      );
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          'http:seerr.example.com',
        ),
        isTrue,
      );
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          'https://seerr.example.com',
        ),
        isFalse,
      );
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          'seerr.example.com:5055',
        ),
        isFalse,
      );
    });

    // Context: User enters non-HTTPS schemes, embedded credentials, query strings, fragments, leading slashes, or whitespace.
    // Expected result: Rejects every invalid input and returns null.
    test(
      'tryNormalizeUserInputUrl_ftpOrEmbeddedCredentialsOrQueryOrFragment_returnsNull',
      () {
        const List<String> invalidUserInputs = <String>[
          '',
          '   ',
          'ftp://seerr.example.com',
          'ws://seerr.example.com',
          'user:pass@seerr.example.com',
          'https://user:pass@seerr.example.com',
          'seerr.example.com?token=secret',
          'seerr.example.com/seerr#section',
          '//seerr.example.com',
          '/seerr',
          'seerr example.com',
        ];

        for (final String invalidInput in invalidUserInputs) {
          expect(
            OpenfinServerUrlValidator.tryNormalizeUserInputUrl(invalidInput),
            isNull,
            reason: invalidInput,
          );
        }
      },
    );

    // Context: VPN server URLs using HTTPS, RFC 1918, CGNAT, IPv6 ULA, narrow AllowedIPs, internal tunnel-DNS hosts, or schemeless VPN inputs.
    // Expected result: Every permitted VPN server URL normalizes cleanly while preserving explicit private HTTP or defaulting schemeless inputs to HTTPS.
    test(
      'tryNormalizeVpnServerUrl_httpsAndPrivateSubnets_returnsCanonicalUrl',
      () {
        final List<IpCidrBlock> explicitAllowedBlocks = <IpCidrBlock>[
          IpCidrValidator.tryParseCidr('198.51.100.0/24')!,
        ];

        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            'https://jellyfin.example.com:8443/jellyfin/',
          ),
          'https://jellyfin.example.com:8443/jellyfin',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            'http://10.8.0.1:8096/jellyfin/',
          ),
          'http://10.8.0.1:8096/jellyfin',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            'http://100.64.10.5:5055/',
          ),
          'http://100.64.10.5:5055',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            'http://[fd42:42:42::1]:8096/',
          ),
          'http://[fd42:42:42::1]:8096',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            'http://jellyfin.lan:8096/',
          ),
          'http://jellyfin.lan:8096',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            'http://198.51.100.25:8096/',
            allowedIpBlocks: explicitAllowedBlocks,
          ),
          'http://198.51.100.25:8096',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnUserInputUrl(
            'media.internal:8443/jellyfin/',
          ),
          'https://media.internal:8443/jellyfin',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnUserInputUrl(
            'http://192.168.1.50:8096/',
          ),
          'http://192.168.1.50:8096',
        );
      },
    );

    // Context: VPN server URLs using cleartext HTTP toward public IPs/domains, loopback literals, or wildcard 0.0.0.0/0 AllowedIPs.
    // Expected result: Every disallowed public or loopback VPN URL is rejected with null.
    test('tryNormalizeVpnServerUrl_publicCleartextHttp_returnsNull', () {
      final List<IpCidrBlock> wildcardBlocks = <IpCidrBlock>[
        IpCidrValidator.tryParseCidr('0.0.0.0/0')!,
      ];

      for (final String disallowedVpnUrl in <String>[
        'http://jellyfin.example.com',
        'http://203.0.113.10:8096',
        'http://127.0.0.1:8096',
        'https://127.0.0.1:8443',
        'https://localhost:8443',
        'http://[2001:db8::1]:8096',
        'http://admin:secret@10.8.0.1:8096',
        'http://10.8.0.1:8096?api_key=1',
      ]) {
        expect(
          OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            disallowedVpnUrl,
            allowedIpBlocks: wildcardBlocks,
          ),
          isNull,
          reason: disallowedVpnUrl,
        );
      }
    });

    // Context: Vault read hydration validates stored vpnServerUrl values after a WireGuard profile with narrow AllowedIPs has been rotated or deleted.
    // Expected result: tryNormalizeStoredVpnServerUrl preserves structural non-loopback HTTP/HTTPS URLs while rejecting loopback, userInfo, query/fragment, and non-HTTP schemes.
    test(
      'tryNormalizeStoredVpnServerUrl_narrowSubnetHttpVsLoopbackAndDecorated_validatesStructurally',
      () {
        expect(
          OpenfinServerUrlValidator.tryNormalizeStoredVpnServerUrl(
            '  http://198.51.100.25:8096/jellyfin/  ',
          ),
          'http://198.51.100.25:8096/jellyfin',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeStoredVpnServerUrl(
            'https://media.example.com:8443/',
          ),
          'https://media.example.com:8443',
        );

        for (final String invalidStoredVpnUrl in <String>[
          'http://127.0.0.1:8096',
          'https://localhost:8443',
          'http://[::1]:8096',
          'http://admin:secret@198.51.100.25:8096',
          'http://198.51.100.25:8096?api_key=1',
          'http://198.51.100.25:8096#frag',
          'ftp://198.51.100.25:8096',
        ]) {
          expect(
            OpenfinServerUrlValidator.tryNormalizeStoredVpnServerUrl(
              invalidStoredVpnUrl,
            ),
            isNull,
            reason: invalidStoredVpnUrl,
          );
        }
      },
    );

    // Context: Authenticated 127.0.0.1 loopback capability-bridge wire URLs, stream URLs with query strings, and diagnostic token strings.
    // Expected result: Valid capability URLs normalize, resource URLs pass isVerifiedLoopbackBridgeUrl, and redactLoopbackBridgeToken scrubs the 64-hex token.
    test(
      'tryNormalizeWireBaseUrl_verifiedLoopbackCapabilityUrl_returnsCanonicalUrl',
      () {
        const String validToken =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
        const String wireUrl =
            'http://127.0.0.1:51234/t/$validToken/jellyfin/jellyfin/';

        expect(
          OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(wireUrl),
          'http://127.0.0.1:51234/t/$validToken/jellyfin/jellyfin',
        );
        expect(
          OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(
            'http://127.0.0.1:51234/t/$validToken/jellyfin/Videos/1/stream.mkv?Static=true',
          ),
          isTrue,
        );
        expect(
          OpenfinServerUrlValidator.extractCanonicalOrigin(
            'http://10.8.0.1:80',
          ),
          'http://10.8.0.1',
        );
        expect(
          OpenfinServerUrlValidator.extractCanonicalOrigin(
            'https://[fd42:42:42::1]:8443/jellyfin',
          ),
          'https://[fd42:42:42::1]:8443',
        );

        final String
        scrubbed = OpenfinServerUrlValidator.redactLoopbackBridgeToken(
          'Failed loading http://127.0.0.1:51234/t/$validToken/jellyfin/Videos/1',
        );
        expect(scrubbed, isNot(contains(validToken)));
        expect(
          scrubbed,
          'Failed loading http://127.0.0.1:51234/t/<redacted-bridge-token>/jellyfin/Videos/1',
        );
      },
    );

    // Context: Unauthenticated loopback HTTP URLs, wrong token lengths, unknown origin slots, or raw LAN cleartext HTTP URLs are passed as wire base URLs.
    // Expected result: tryNormalizeWireBaseUrl rejects every unverified HTTP URL with null so raw OS sockets never dial cleartext servers.
    test(
      'tryNormalizeWireBaseUrl_unverifiedLoopbackOrRemoteHttp_returnsNull',
      () {
        const String validToken =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

        for (final String rejectedWireUrl in <String>[
          'http://10.8.0.1:8096',
          'http://192.168.1.20:8096',
          'http://127.0.0.1:51234/jellyfin',
          'http://127.0.0.1:51234/t/short-token/jellyfin',
          'http://127.0.0.1:51234/t/$validToken/unknownslot',
          'http://localhost:51234/t/$validToken/jellyfin',
          'http://127.0.0.1:51234/t/$validToken/jellyfin?query=1',
        ]) {
          expect(
            OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(rejectedWireUrl),
            isNull,
            reason: rejectedWireUrl,
          );
        }
      },
    );

    // Context: A log message contains a 256-bit LAN Cast relay URL with `/c/<64-hex-token>/...`.
    // Expected result: redactCastRelayToken masks the token with `<redacted-cast-token>` without altering the remaining path.
    test('redactCastRelayToken_validToken_redactsToPlaceholder', () {
      const String castToken =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      final String redacted = OpenfinServerUrlValidator.redactCastRelayToken(
        'Relaying http://192.168.1.42:54321/c/$castToken/Videos/item1/stream.mp4?Static=true',
      );

      expect(redacted, isNot(contains(castToken)));
      expect(
        redacted,
        'Relaying http://192.168.1.42:54321/c/${OpenfinServerUrlValidator.redactedCastRelayTokenPlaceholder}/Videos/item1/stream.mp4?Static=true',
      );
    });

    // Context: A diagnostic message contains both a loopback bridge `/t/<64-hex>` token and a LAN Cast relay `/c/<64-hex>` token.
    // Expected result: redactCapabilityTokens scrubs both tokens into their respective placeholders.
    test('redactCapabilityTokens_loopbackAndCastTokens_redactsBoth', () {
      const String bridgeToken =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const String castToken =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

      final String redacted = OpenfinServerUrlValidator.redactCapabilityTokens(
        'bridge=http://127.0.0.1:50000/t/$bridgeToken/jellyfin relay=http://192.168.1.42:54321/c/$castToken/Videos/1/master.m3u8',
      );

      expect(redacted, isNot(contains(bridgeToken)));
      expect(redacted, isNot(contains(castToken)));
      expect(
        redacted,
        contains(
          '/t/${OpenfinServerUrlValidator.redactedBridgeTokenPlaceholder}/',
        ),
      );
      expect(
        redacted,
        contains(
          '/c/${OpenfinServerUrlValidator.redactedCastRelayTokenPlaceholder}/',
        ),
      );
    });

    // Context: Candidate media, subtitle, and artwork URLs match Openfin's active RFC 1918 LAN Cast relay base URL and 64-hex token.
    // Expected result: isVerifiedLanCastRelayUrl returns true for every authorized URL while preserving query parameters.
    test('isVerifiedLanCastRelayUrl_matchingActiveSession_returnsTrue', () {
      const String activeToken =
          'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
      const String activeBaseUrl = 'http://192.168.1.42:54321/c/$activeToken';

      for (final String authorizedUrl in <String>[
        '$activeBaseUrl/Videos/item1/stream.mp4?Static=true&api_key=abc',
        '$activeBaseUrl/Videos/item1/master.m3u8?PlaySessionId=p1',
        '$activeBaseUrl/Videos/item1/Subtitles/3/Stream.vtt',
        '$activeBaseUrl/Items/item1/Images/Backdrop?maxWidth=1920',
      ]) {
        expect(
          OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
            authorizedUrl,
            expectedRelayBaseUrl: activeBaseUrl,
          ),
          isTrue,
          reason: authorizedUrl,
        );
      }
    });

    // Context: Candidate URLs have wrong token, wrong port, wrong host, non-RFC 1918 base, embedded credentials, fragment, or path traversal.
    // Expected result: isVerifiedLanCastRelayUrl returns false for every unauthorized or malformed candidate URL.
    test(
      'isVerifiedLanCastRelayUrl_wrongTokenPortHostOrTraversal_returnsFalse',
      () {
        const String activeToken =
            'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
        const String wrongToken =
            '0000000000000000000000000000000000000000000000000000000000000000';
        const String activeBaseUrl = 'http://192.168.1.42:54321/c/$activeToken';

        for (final String rejectedUrl in <String>[
          'http://192.168.1.42:54321/c/$wrongToken/Videos/item1/stream.mp4',
          'http://192.168.1.42:54322/c/$activeToken/Videos/item1/stream.mp4',
          'http://192.168.1.99:54321/c/$activeToken/Videos/item1/stream.mp4',
          'https://192.168.1.42:54321/c/$activeToken/Videos/item1/stream.mp4',
          'http://user:pass@192.168.1.42:54321/c/$activeToken/Videos/item1/stream.mp4',
          '$activeBaseUrl/Videos/item1/stream.mp4#frag',
          '$activeBaseUrl/',
          activeBaseUrl,
          '$activeBaseUrl/Videos/item1/../Users',
          '$activeBaseUrl/Videos/item1/%2e%2e/Users',
          '$activeBaseUrl/Videos/item1//stream.mp4',
          '$activeBaseUrl/Videos/item1/%2fstream.mp4',
          '$activeBaseUrl/Videos/item1/%5cstream.mp4',
        ]) {
          expect(
            OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
              rejectedUrl,
              expectedRelayBaseUrl: activeBaseUrl,
            ),
            isFalse,
            reason: rejectedUrl,
          );
        }

        // Non-RFC 1918 base URL (loopback or public IP) must also be rejected.
        expect(
          OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
            'http://127.0.0.1:54321/c/$activeToken/Videos/item1/stream.mp4',
            expectedRelayBaseUrl: 'http://127.0.0.1:54321/c/$activeToken',
          ),
          isFalse,
        );
      },
    );

    // Context: A log string contains a 256-bit Phone Companion pairing URL with `/pair/<64-hex>` and subroutes.
    // Expected result: redactCompanionPairingToken masks every 64-hex pairing token into `<redacted-pairing-token>` while preserving host, port, and subroute.
    test('redactCompanionPairingToken_masks64HexPairingSegment', () {
      const String pairingToken =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      final String redactedRoot =
          OpenfinServerUrlValidator.redactCompanionPairingToken(
            'Pairing at http://192.168.1.42:54321/pair/$pairingToken',
          );
      final String redactedStatus =
          OpenfinServerUrlValidator.redactCompanionPairingToken(
            'GET http://192.168.1.42:54321/pair/$pairingToken/status',
          );

      expect(redactedRoot, isNot(contains(pairingToken)));
      expect(
        redactedRoot,
        'Pairing at http://192.168.1.42:54321/pair/${OpenfinServerUrlValidator.redactedCompanionPairingTokenPlaceholder}',
      );
      expect(redactedStatus, isNot(contains(pairingToken)));
      expect(
        redactedStatus,
        'GET http://192.168.1.42:54321/pair/${OpenfinServerUrlValidator.redactedCompanionPairingTokenPlaceholder}/status',
      );
    });

    // Context: A diagnostic message contains loopback bridge (`/t/`), Cast relay (`/c/`), and Phone Companion (`/pair/`) 64-hex tokens together.
    // Expected result: redactCapabilityTokens masks all three tokens into their respective redacted placeholders.
    test('redactCapabilityTokens_masksBridgeCastAndPairingTokens', () {
      const String bridgeToken =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const String castToken =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      const String pairingToken =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

      final String redacted = OpenfinServerUrlValidator.redactCapabilityTokens(
        'bridge=http://127.0.0.1:50000/t/$bridgeToken/jellyfin '
        'cast=http://192.168.1.42:54321/c/$castToken/Videos/1/stream.mp4 '
        'pair=http://192.168.1.42:54322/pair/$pairingToken/submit',
      );

      expect(redacted, isNot(contains(bridgeToken)));
      expect(redacted, isNot(contains(castToken)));
      expect(redacted, isNot(contains(pairingToken)));
      expect(
        redacted,
        contains(
          '/t/${OpenfinServerUrlValidator.redactedBridgeTokenPlaceholder}/',
        ),
      );
      expect(
        redacted,
        contains(
          '/c/${OpenfinServerUrlValidator.redactedCastRelayTokenPlaceholder}/',
        ),
      );
      expect(
        redacted,
        contains(
          '/pair/${OpenfinServerUrlValidator.redactedCompanionPairingTokenPlaceholder}/',
        ),
      );
    });
  });
}

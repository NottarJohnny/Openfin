import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('LoopbackProxyBypassRulesTest', () {
    // Context: Loopback hosts in IPv4, localhost, IPv6, bracketed IPv6, and 127.0.0.0/8 formats are evaluated.
    // Expected result: Every loopback host resolves to DIRECT and ignores any external proxy fallback.
    test('resolveProxyDirective_loopbackHosts_returnsDirect', () {
      int fallbackInvocationCount = 0;
      String fallbackProxyResolver(Uri targetUri) {
        fallbackInvocationCount += 1;
        return 'PROXY corp-proxy.local:8080';
      }

      const List<String> loopbackHosts = <String>[
        '127.0.0.1',
        '127.0.0.2',
        'localhost',
        'LOCALHOST',
        '::1',
        '[::1]',
      ];

      for (final String host in loopbackHosts) {
        expect(LoopbackProxyBypassRules.isLoopbackHost(host), isTrue);
      }

      final List<Uri> loopbackUris = <Uri>[
        Uri.parse('http://127.0.0.1:45123/s/jellyfin/System/Info'),
        Uri.parse('http://localhost:45123/s/seerr/api/v1/status'),
        Uri.parse('http://[::1]:45123/s/jellyfin/Users/Me'),
      ];

      for (final Uri loopbackUri in loopbackUris) {
        expect(LoopbackProxyBypassRules.isLoopbackUri(loopbackUri), isTrue);
        expect(
          LoopbackProxyBypassRules.resolveProxyDirective(
            loopbackUri,
            fallbackProxyResolver: fallbackProxyResolver,
          ),
          LoopbackProxyBypassRules.directProxyDirective,
        );
      }

      expect(fallbackInvocationCount, 0);
    });

    // Context: An external HTTPS server URI is evaluated with a custom fallback proxy resolver supplied.
    // Expected result: isLoopbackUri returns false and resolveProxyDirective delegates to the fallback resolver.
    test(
      'resolveProxyDirective_externalHttpsHost_delegatesToFallbackResolver',
      () {
        final Uri externalUri = Uri.parse(
          'https://jellyfin.example.com:8920/System/Info/Public',
        );
        Uri? capturedUri;

        final String directive = LoopbackProxyBypassRules.resolveProxyDirective(
          externalUri,
          fallbackProxyResolver: (Uri candidateUri) {
            capturedUri = candidateUri;
            return 'PROXY wifi-proxy.example.net:3128; DIRECT';
          },
        );

        expect(LoopbackProxyBypassRules.isLoopbackUri(externalUri), isFalse);
        expect(capturedUri, externalUri);
        expect(directive, 'PROXY wifi-proxy.example.net:3128; DIRECT');
      },
    );

    // Context: An external URI is evaluated without a fallback resolver and blank or malformed hosts are checked.
    // Expected result: Non-loopback hosts return false and resolveProxyDirective defaults safely to DIRECT.
    test('resolveProxyDirective_externalWithoutFallback_returnsDirect', () {
      expect(LoopbackProxyBypassRules.isLoopbackHost(''), isFalse);
      expect(LoopbackProxyBypassRules.isLoopbackHost('   '), isFalse);
      expect(LoopbackProxyBypassRules.isLoopbackHost('192.168.1.10'), isFalse);
      expect(LoopbackProxyBypassRules.isLoopbackHost('127.0.0.999'), isFalse);
      expect(
        LoopbackProxyBypassRules.resolveProxyDirective(
          Uri.parse('https://seerr.example.com/api/v1/status'),
        ),
        LoopbackProxyBypassRules.directProxyDirective,
      );
    });
  });
}

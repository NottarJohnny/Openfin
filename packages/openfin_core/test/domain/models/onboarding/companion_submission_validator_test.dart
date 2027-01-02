import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('CompanionSubmissionValidatorTest', () {
    const CompanionOnboardingCapabilities allCapabilitiesEnabled =
        CompanionOnboardingCapabilities(
          isWireguardEnabled: true,
          isJellyfinEnabled: true,
          isSeerrEnabled: true,
        );

    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 220 - index)),
    );

    String buildSampleWireguardConfig({String allowedIps = '10.8.0.0/24'}) {
      return '''
[Interface]
PrivateKey = $validPrivateKey
Address = 10.8.0.2/32
DNS = 10.8.0.1

[Peer]
PublicKey = $validPeerPublicKey
Endpoint = vpn.example.com:51820
AllowedIPs = $allowedIps
PersistentKeepalive = 25
''';
    }

    Future<ObjectResult<WireguardTunnelProfile>> buildValidatedWireguardResult(
      ParseWireguardConfigRequest request, {
      String allowedIpCidr = '198.51.100.0/24',
    }) async {
      final WireguardTunnelProfile profile = WireguardTunnelProfile(
        profileName:
            request.suggestedProfileName ??
            WireguardTunnelProfile.defaultProfileName,
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: validPrivateKey,
          addresses: const <String>['10.8.0.2/32'],
          dnsServers: const <String>['10.8.0.1'],
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: validPeerPublicKey,
          endpoint: 'vpn.example.com:51820',
          allowedIps: <String>[allowedIpCidr],
          persistentKeepaliveSeconds: 25,
        ),
      );
      return WireguardProfileValidator.validateAndNormalize(
        profile,
        actionType: request.actionType,
      );
    }

    // Context: The phone submits an empty JSON object, null, or blank integration sections.
    // Expected result: Returns invalid result with companionOnboardingInvalidPayload on the payload field.
    test('validate_emptyPayload_returnsValidationError', () async {
      final CompanionPayloadValidationResult emptyObjectResult =
          await CompanionSubmissionValidator.validate(
            decodedJson: const <String, Object?>{},
            capabilities: allCapabilitiesEnabled,
          );
      final CompanionPayloadValidationResult blankSectionsResult =
          await CompanionSubmissionValidator.validate(
            decodedJson: const <String, Object?>{
              'wireguard': <String, Object?>{'configText': '   '},
              'jellyfin': <String, Object?>{'webServerUrl': '  '},
              'seerr': <String, Object?>{'authMode': 'jellyfin'},
            },
            capabilities: allCapabilitiesEnabled,
          );
      final CompanionPayloadValidationResult nonMapResult =
          await CompanionSubmissionValidator.validate(
            decodedJson: const <Object?>[],
            capabilities: allCapabilitiesEnabled,
          );

      for (final CompanionPayloadValidationResult result
          in <CompanionPayloadValidationResult>[
            emptyObjectResult,
            blankSectionsResult,
            nonMapResult,
          ]) {
        expect(result.isValid, isFalse);
        expect(result.payload, isNull);
        expect(result.errors, isNotEmpty);
        expect(
          result.errors.first.errorCode,
          OpenfinErrorCodes.companionOnboardingInvalidPayload,
        );
      }
    });

    // Context: User enters an explicit cleartext http:// URL for Jellyfin or Seerr Web Mode.
    // Expected result: Returns invalid field errors with insecureHttpUrlRejected per ADR-0005.
    test(
      'validate_cleartextHttpWebUrl_returnsInsecureHttpFieldError',
      () async {
        final CompanionPayloadValidationResult result =
            await CompanionSubmissionValidator.validate(
              decodedJson: const <String, Object?>{
                'jellyfin': <String, Object?>{
                  'webServerUrl': 'http://jellyfin.example.com:8096',
                },
                'seerr': <String, Object?>{
                  'webServerUrl': 'HTTP://seerr.example.com:5055',
                },
              },
              capabilities: allCapabilitiesEnabled,
            );

        expect(result.isValid, isFalse);
        expect(result.payload, isNull);
        expect(
          result.errors.any(
            (CompanionFieldValidationError error) =>
                error.fieldKey == 'jellyfin.webServerUrl' &&
                error.errorCode == OpenfinErrorCodes.insecureHttpUrlRejected,
          ),
          isTrue,
        );
        expect(
          result.errors.any(
            (CompanionFieldValidationError error) =>
                error.fieldKey == 'seerr.webServerUrl' &&
                error.errorCode == OpenfinErrorCodes.insecureHttpUrlRejected,
          ),
          isTrue,
        );
      },
    );

    // Context: Submission bundles a WireGuard .conf declaring AllowedIPs=198.51.100.0/24 alongside a Jellyfin VPN URL http://198.51.100.25:8096/.
    // Expected result: WireGuard validates first so its newly parsed AllowedIPs immediately authorize the VPN URL in the same request.
    test(
      'validate_wireguardWithVpnUrlInNewAllowedIps_returnsNormalizedPayload',
      () async {
        final CompanionPayloadValidationResult result =
            await CompanionSubmissionValidator.validate(
              decodedJson: <String, Object?>{
                'wireguard': <String, Object?>{
                  'profileName': 'Home Tunnel',
                  'configText': buildSampleWireguardConfig(
                    allowedIps: '198.51.100.0/24',
                  ),
                },
                'jellyfin': const <String, Object?>{
                  'vpnServerUrl': 'http://198.51.100.25:8096/jellyfin/',
                  'useSameUrlForVpn': false,
                },
              },
              capabilities: allCapabilitiesEnabled,
              wireguardConfigValidator: buildValidatedWireguardResult,
            );

        expect(result.isValid, isTrue);
        expect(result.errors, isEmpty);
        expect(result.payload?.wireguard?.profileName, 'Home Tunnel');
        expect(
          result.payload?.wireguard?.validatedProfile?.peerConfig.allowedIps,
          <String>['198.51.100.0/24'],
        );
        expect(result.payload?.jellyfin?.webServerUrl, isNull);
        expect(
          result.payload?.jellyfin?.vpnServerUrl,
          'http://198.51.100.25:8096/jellyfin',
        );
        expect(result.payload?.jellyfin?.isVpnOnly, isTrue);
        expect(result.payload?.hasAnyVpnOnlyEndpoint, isTrue);
      },
    );

    // Context: Jellyfin submits a username without a password, and Seerr submits a password without an identifier.
    // Expected result: Returns invalidServerCredentials field errors on jellyfin.password and seerr.identifier.
    test(
      'validate_partialCredentialsMissingPassword_returnsFieldError',
      () async {
        final CompanionPayloadValidationResult result =
            await CompanionSubmissionValidator.validate(
              decodedJson: const <String, Object?>{
                'jellyfin': <String, Object?>{
                  'webServerUrl': 'jellyfin.example.com',
                  'username': 'alice',
                  'password': '',
                },
                'seerr': <String, Object?>{
                  'webServerUrl': 'seerr.example.com',
                  'authMode': 'local',
                  'identifier': '',
                  'password': 'seerr-only-password',
                },
              },
              capabilities: allCapabilitiesEnabled,
            );

        expect(result.isValid, isFalse);
        expect(result.payload, isNull);
        expect(
          result.errors.any(
            (CompanionFieldValidationError error) =>
                error.fieldKey == 'jellyfin.password' &&
                error.errorCode == OpenfinErrorCodes.invalidServerCredentials,
          ),
          isTrue,
        );
        expect(
          result.errors.any(
            (CompanionFieldValidationError error) =>
                error.fieldKey == 'seerr.identifier' &&
                error.errorCode == OpenfinErrorCodes.invalidServerCredentials,
          ),
          isTrue,
        );
      },
    );

    // Context: A crafted HTTP payload submits WireGuard and Seerr sections while those capability flags are disabled on TV.
    // Expected result: Rejects both disabled sections with featureFlagUnsupportedOnPlatform field errors.
    test(
      'validate_disabledIntegrationSubmitted_returnsRejectedFieldError',
      () async {
        final CompanionPayloadValidationResult result =
            await CompanionSubmissionValidator.validate(
              decodedJson: <String, Object?>{
                'wireguard': <String, Object?>{
                  'configText': buildSampleWireguardConfig(),
                },
                'seerr': const <String, Object?>{
                  'webServerUrl': 'https://seerr.example.com',
                },
              },
              capabilities: const CompanionOnboardingCapabilities(
                isWireguardEnabled: false,
                isJellyfinEnabled: true,
                isSeerrEnabled: false,
              ),
            );

        expect(result.isValid, isFalse);
        expect(
          result.errors.any(
            (CompanionFieldValidationError error) =>
                error.fieldKey == 'wireguard' &&
                error.errorCode ==
                    OpenfinErrorCodes.featureFlagUnsupportedOnPlatform,
          ),
          isTrue,
        );
        expect(
          result.errors.any(
            (CompanionFieldValidationError error) =>
                error.fieldKey == 'seerr' &&
                error.errorCode ==
                    OpenfinErrorCodes.featureFlagUnsupportedOnPlatform,
          ),
          isTrue,
        );
      },
    );

    // Context: Full valid onboarding payload submits WireGuard .conf, schemeless Jellyfin Web+VPN URLs with credentials, and Seerr local credentials.
    // Expected result: Normalizes all URLs and redacts WireGuard config text, Jellyfin password, and Seerr password in toString().
    test(
      'validate_validFullPayload_normalizesUrlsAndRedactsSecretsInToString',
      () async {
        const String jellyfinSecretPassword = 'jf-super-secret-password-42';
        const String seerrSecretPassword = 'sr-super-secret-password-99';
        final String wireguardConfig = buildSampleWireguardConfig();

        final CompanionPayloadValidationResult result =
            await CompanionSubmissionValidator.validate(
              decodedJson: <String, Object?>{
                'wireguard': <String, Object?>{
                  'profileName': '  Living Room VPN  ',
                  'configText': wireguardConfig,
                },
                'jellyfin': const <String, Object?>{
                  'webServerUrl': '  jellyfin.example.com/media/  ',
                  'vpnServerUrl': 'http://10.8.0.1:8096/media/',
                  'useSameUrlForVpn': false,
                  'username': '  alice  ',
                  'password': jellyfinSecretPassword,
                },
                'seerr': const <String, Object?>{
                  'webServerUrl': 'seerr.example.com/',
                  'useSameUrlForVpn': true,
                  'authMode': 'local',
                  'identifier': 'alice@example.com',
                  'password': seerrSecretPassword,
                },
              },
              capabilities: allCapabilitiesEnabled,
              wireguardConfigValidator: (ParseWireguardConfigRequest request) =>
                  buildValidatedWireguardResult(
                    request,
                    allowedIpCidr: '10.8.0.0/24',
                  ),
            );

        expect(result.isValid, isTrue);
        final CompanionSubmittedPayload payload = result.payload!;
        expect(payload.wireguard?.profileName, 'Living Room VPN');
        expect(
          payload.jellyfin?.webServerUrl,
          'https://jellyfin.example.com/media',
        );
        expect(payload.jellyfin?.vpnServerUrl, 'http://10.8.0.1:8096/media');
        expect(payload.jellyfin?.username, 'alice');
        expect(payload.jellyfin?.hasCredentials, isTrue);
        expect(payload.seerr?.webServerUrl, 'https://seerr.example.com');
        expect(payload.seerr?.useSameUrlForVpn, isTrue);
        expect(payload.seerr?.authMode, SeerrAuthMode.local);
        expect(payload.seerr?.hasCredentials, isTrue);

        final String debugString = payload.toString();
        expect(debugString, isNot(contains(validPrivateKey)));
        expect(debugString, isNot(contains(jellyfinSecretPassword)));
        expect(debugString, isNot(contains(seerrSecretPassword)));
        expect(debugString, contains('<redacted>'));
      },
    );

    // Context: Phone submits Jellyfin and Seerr Web-only URLs with useSameUrlForVpn set to false and blank or omitted vpnServerUrl.
    // Expected result: Both sections validate cleanly and normalize useSameUrlForVpn to true with vpnServerUrl set to null so downstream dual-endpoint checks never fail.
    test(
      'validate_webOnlySubmissionWithUseSameUrlFalseAndBlankVpn_normalizesUseSameUrlToTrue',
      () async {
        final CompanionPayloadValidationResult result =
            await CompanionSubmissionValidator.validate(
              decodedJson: const <String, Object?>{
                'jellyfin': <String, Object?>{
                  'webServerUrl': 'https://jellyfin.example.com/media/',
                  'vpnServerUrl': '   ',
                  'useSameUrlForVpn': false,
                },
                'seerr': <String, Object?>{
                  'webServerUrl': 'seerr.example.com/',
                  'vpnServerUrl': null,
                  'useSameUrlForVpn': false,
                },
              },
              capabilities: allCapabilitiesEnabled,
            );

        expect(result.isValid, isTrue);
        expect(result.errors, isEmpty);
        final CompanionSubmittedPayload payload = result.payload!;

        expect(
          payload.jellyfin?.webServerUrl,
          'https://jellyfin.example.com/media',
        );
        expect(payload.jellyfin?.vpnServerUrl, isNull);
        expect(payload.jellyfin?.useSameUrlForVpn, isTrue);
        expect(payload.jellyfin?.isVpnOnly, isFalse);

        expect(payload.seerr?.webServerUrl, 'https://seerr.example.com');
        expect(payload.seerr?.vpnServerUrl, isNull);
        expect(payload.seerr?.useSameUrlForVpn, isTrue);
        expect(payload.seerr?.isVpnOnly, isFalse);
      },
    );
  });
}

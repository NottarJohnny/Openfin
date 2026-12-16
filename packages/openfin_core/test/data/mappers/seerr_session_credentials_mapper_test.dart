import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_core/src/data/mappers/seerr_session_credentials_mapper.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrSessionCredentialsMapperTest', () {
    const SeerrSessionCredentialsMapper mapper =
        SeerrSessionCredentialsMapper();
    const SeerrSessionCredentials validCredentials = SeerrSessionCredentials(
      serverUrl: '  https://seerr.local:5055/seerr//  ',
      authMode: SeerrAuthMode.jellyfin,
      userId: ' user-7 ',
      username: ' alice ',
      sessionCredential: ' connect.sid=seerr-secret-cookie ',
    );

    // Context: Candidate Seerr credentials contain padded strings and an HTTPS reverse-proxy subpath URL.
    // Expected result: validateAndNormalize trims fields, normalizes the HTTPS URL, and round-trips through passwordless JSON.
    test(
      'encodeAndDecode_validPaddedCredentials_normalizesAndRoundTripsPasswordlessJson',
      () {
        final ObjectResult<SeerrSessionCredentials> validationResult = mapper
            .validateAndNormalize(validCredentials, ResultActionType.update);

        expect(validationResult.isSuccess, isTrue);
        final SeerrSessionCredentials normalized = validationResult.data!;
        expect(
          normalized,
          const SeerrSessionCredentials(
            serverUrl: 'https://seerr.local:5055/seerr',
            authMode: SeerrAuthMode.jellyfin,
            userId: 'user-7',
            username: 'alice',
            sessionCredential: 'connect.sid=seerr-secret-cookie',
          ),
        );

        final String encodedJson = mapper.encodeToJson(normalized);
        expect(encodedJson.toLowerCase(), isNot(contains('password')));

        final ObjectResult<SeerrSessionCredentials?> decodedResult = mapper
            .decodeFromJson(encodedJson, ResultActionType.fetch);
        expect(decodedResult.isSuccess, isTrue);
        expect(decodedResult.data, normalized);
      },
    );

    // Context: Candidate Seerr credentials have a cleartext HTTP URL, embedded userInfo, or a blank session credential.
    // Expected result: validateAndNormalize returns validationError with the matching error code.
    test(
      'validateAndNormalize_invalidUrlOrBlankField_returnsValidationError',
      () {
        for (final String rejectedUrl in <String>[
          'http://localhost:5055',
          'https://user:pw@seerr.local',
        ]) {
          final ObjectResult<SeerrSessionCredentials> invalidUrlResult = mapper
              .validateAndNormalize(
                validCredentials.copyWith(serverUrl: rejectedUrl),
                ResultActionType.update,
              );
          expect(
            invalidUrlResult.status,
            ResultStatus.validationError,
            reason: rejectedUrl,
          );
          expect(
            invalidUrlResult.error?.code,
            OpenfinErrorCodes.invalidServerUrl,
            reason: rejectedUrl,
          );
        }

        final ObjectResult<SeerrSessionCredentials> blankCredentialResult =
            mapper.validateAndNormalize(
              validCredentials.copyWith(sessionCredential: '  '),
              ResultActionType.update,
            );

        expect(blankCredentialResult.status, ResultStatus.validationError);
        expect(
          blankCredentialResult.error?.code,
          OpenfinErrorCodes.invalidServerCredentials,
        );
      },
    );

    // Context: Stored Seerr payloads include malformed JSON with a cookie secret, a forbidden password field, wrong types, unknown authMode, or an invalid URL.
    // Expected result: decodeFromJson returns secureCredentialsCorrupted and records only FormatException runtimeType without leaking secrets.
    test(
      'decodeFromJson_malformedOrSchemaInvalidPayloads_returnsRedactedCorruptedFailure',
      () {
        final ObjectResult<SeerrSessionCredentials?> malformedResult = mapper
            .decodeFromJson('{broken-cookie-xyz', ResultActionType.fetch);
        expect(malformedResult.isFailure, isTrue);
        expect(
          malformedResult.error?.code,
          OpenfinErrorCodes.secureCredentialsCorrupted,
        );
        expect(malformedResult.error?.cause, FormatException);
        expect(
          '${malformedResult.error?.cause}',
          isNot(contains('cookie-xyz')),
        );

        const List<String> schemaInvalidPayloads = <String>[
          '{"serverUrl":"https://seerr.local","authMode":"local","userId":"u","username":"n","sessionCredential":"c","password":"pw"}',
          '{"serverUrl":"https://seerr.local","authMode":"local","userId":99,"username":"n","sessionCredential":"c"}',
          '{"serverUrl":"https://seerr.local","authMode":"oauth","userId":"u","username":"n","sessionCredential":"c"}',
          '{"serverUrl":"http://localhost:5055","authMode":"local","userId":"u","username":"n","sessionCredential":"c"}',
          '{"serverUrl":"ftp://seerr.local","authMode":"local","userId":"u","username":"n","sessionCredential":"c"}',
        ];

        for (final String invalidPayload in schemaInvalidPayloads) {
          final ObjectResult<SeerrSessionCredentials?> result = mapper
              .decodeFromJson(invalidPayload, ResultActionType.fetch);
          expect(result.isFailure, isTrue, reason: invalidPayload);
          expect(
            result.error?.code,
            OpenfinErrorCodes.secureCredentialsCorrupted,
          );
        }
      },
    );

    // Context: A v1 stored Seerr JSON payload omits useSameUrlForVpn and vpnServerUrl.
    // Expected result: decodeFromJson hydrates it losslessly with useSameUrlForVpn true and resolves serverUrl in both modes.
    test('decodeFromJson_v1LegacyPayload_hydratesWithUseSameUrlForVpnTrue', () {
      const String legacyV1Payload =
          '{"serverUrl":"https://seerr.example.com","authMode":"jellyfin","userId":"u7","username":"alice","sessionCredential":"connect.sid=123"}';

      final ObjectResult<SeerrSessionCredentials?> decodedResult = mapper
          .decodeFromJson(legacyV1Payload, ResultActionType.fetch);

      expect(decodedResult.isSuccess, isTrue);
      final SeerrSessionCredentials hydrated = decodedResult.data!;
      expect(hydrated.useSameUrlForVpn, isTrue);
      expect(hydrated.vpnServerUrl, isNull);
      expect(
        hydrated.resolveLogicalServerUrl(NetworkTransportMode.web),
        'https://seerr.example.com',
      );
      expect(
        hydrated.resolveLogicalServerUrl(NetworkTransportMode.vpn),
        'https://seerr.example.com',
      );
    });

    // Context: v2 dual-URL and pure VPN-only Seerr credentials are validated, encoded, and decoded.
    // Expected result: Both configurations round-trip losslessly and enforce private-subnet rules on cleartext VPN URLs.
    test(
      'encodeAndDecode_dualModeAndPureVpnOnlyPayloads_roundTripsLosslessly',
      () {
        const SeerrSessionCredentials dualModeCredentials =
            SeerrSessionCredentials(
              serverUrl: 'https://seerr.example.com/',
              vpnServerUrl: 'http://10.8.0.1:5055/seerr/',
              useSameUrlForVpn: false,
              authMode: SeerrAuthMode.jellyfin,
              userId: 'user-7',
              username: 'alice',
              sessionCredential: 'connect.sid=cookie',
            );

        final ObjectResult<SeerrSessionCredentials> dualValidated = mapper
            .validateAndNormalize(dualModeCredentials, ResultActionType.update);
        expect(dualValidated.isSuccess, isTrue);
        final SeerrSessionCredentials dualDecoded = mapper
            .decodeFromJson(
              mapper.encodeToJson(dualValidated.data!),
              ResultActionType.fetch,
            )
            .data!;
        expect(dualDecoded.useSameUrlForVpn, isFalse);
        expect(
          dualDecoded.resolveLogicalServerUrl(NetworkTransportMode.web),
          'https://seerr.example.com',
        );
        expect(
          dualDecoded.resolveLogicalServerUrl(NetworkTransportMode.vpn),
          'http://10.8.0.1:5055/seerr',
        );

        const SeerrSessionCredentials pureVpnCredentials =
            SeerrSessionCredentials(
              serverUrl: '',
              vpnServerUrl: 'http://seerr.internal:5055',
              useSameUrlForVpn: false,
              authMode: SeerrAuthMode.local,
              userId: 'user-7',
              username: 'alice',
              sessionCredential: 'connect.sid=cookie',
            );

        final ObjectResult<SeerrSessionCredentials> pureVpnValidated = mapper
            .validateAndNormalize(pureVpnCredentials, ResultActionType.update);
        expect(pureVpnValidated.isSuccess, isTrue);
        final SeerrSessionCredentials pureVpnDecoded = mapper
            .decodeFromJson(
              mapper.encodeToJson(pureVpnValidated.data!),
              ResultActionType.fetch,
            )
            .data!;
        expect(
          pureVpnDecoded.isMissingUrlForMode(NetworkTransportMode.web),
          isTrue,
        );
        expect(
          pureVpnDecoded.resolveLogicalServerUrl(NetworkTransportMode.vpn),
          'http://seerr.internal:5055',
        );

        final ObjectResult<SeerrSessionCredentials> disallowedVpnUrlResult =
            mapper.validateAndNormalize(
              pureVpnCredentials.copyWith(
                vpnServerUrl: 'http://203.0.113.50:5055',
              ),
              ResultActionType.update,
            );
        expect(disallowedVpnUrlResult.status, ResultStatus.validationError);
        expect(
          disallowedVpnUrlResult.error?.code,
          OpenfinErrorCodes.disallowedVpnServerUrl,
        );
      },
    );
  });
}

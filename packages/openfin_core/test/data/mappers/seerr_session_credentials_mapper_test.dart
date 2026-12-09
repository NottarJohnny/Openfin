import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_core/src/data/mappers/seerr_session_credentials_mapper.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrSessionCredentialsMapperTest', () {
    const SeerrSessionCredentialsMapper mapper =
        SeerrSessionCredentialsMapper();
    const SeerrSessionCredentials validCredentials = SeerrSessionCredentials(
      serverUrl: '  http://seerr.local:5055/seerr//  ',
      authMode: SeerrAuthMode.jellyfin,
      userId: ' user-7 ',
      username: ' alice ',
      sessionCredential: ' connect.sid=seerr-secret-cookie ',
    );

    // Context: Candidate Seerr credentials contain padded strings and a reverse-proxy subpath URL.
    // Expected result: validateAndNormalize trims fields, normalizes the URL, and round-trips through passwordless JSON.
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
            serverUrl: 'http://seerr.local:5055/seerr',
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

    // Context: Candidate Seerr credentials have an invalid server URL or a blank session credential.
    // Expected result: validateAndNormalize returns validationError with the matching error code.
    test(
      'validateAndNormalize_invalidUrlOrBlankField_returnsValidationError',
      () {
        final ObjectResult<SeerrSessionCredentials> invalidUrlResult = mapper
            .validateAndNormalize(
              validCredentials.copyWith(
                serverUrl: 'https://user:pw@seerr.local',
              ),
              ResultActionType.update,
            );
        final ObjectResult<SeerrSessionCredentials> blankCredentialResult =
            mapper.validateAndNormalize(
              validCredentials.copyWith(sessionCredential: '  '),
              ResultActionType.update,
            );

        expect(invalidUrlResult.status, ResultStatus.validationError);
        expect(
          invalidUrlResult.error?.code,
          OpenfinErrorCodes.invalidServerUrl,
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
  });
}

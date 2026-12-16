import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_core/src/data/mappers/jellyfin_session_credentials_mapper.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinSessionCredentialsMapperTest', () {
    const JellyfinSessionCredentialsMapper mapper =
        JellyfinSessionCredentialsMapper();
    const JellyfinSessionCredentials validCredentials =
        JellyfinSessionCredentials(
          serverUrl: '  https://jellyfin.example.com:8920/jellyfin///  ',
          serverId: ' server-1 ',
          userId: ' user-1 ',
          deviceId: ' device-1 ',
          username: ' alice ',
          accessToken: ' jellyfin-secret-token ',
        );

    // Context: Candidate credentials contain valid padded fields and a subpath URL with trailing slashes.
    // Expected result: validateAndNormalize trims fields, normalizes the URL, and round-trips through JSON without a password field.
    test(
      'encodeAndDecode_validPaddedCredentials_normalizesAndRoundTripsPasswordlessJson',
      () {
        final ObjectResult<JellyfinSessionCredentials> validationResult = mapper
            .validateAndNormalize(validCredentials, ResultActionType.update);

        expect(validationResult.isSuccess, isTrue);
        final JellyfinSessionCredentials normalized = validationResult.data!;
        expect(
          normalized,
          const JellyfinSessionCredentials(
            serverUrl: 'https://jellyfin.example.com:8920/jellyfin',
            serverId: 'server-1',
            userId: 'user-1',
            deviceId: 'device-1',
            username: 'alice',
            accessToken: 'jellyfin-secret-token',
          ),
        );

        final String encodedJson = mapper.encodeToJson(normalized);
        expect(encodedJson.toLowerCase(), isNot(contains('password')));

        final ObjectResult<JellyfinSessionCredentials?> decodedResult = mapper
            .decodeFromJson(encodedJson, ResultActionType.fetch);
        expect(decodedResult.isSuccess, isTrue);
        expect(decodedResult.data, normalized);
      },
    );

    // Context: Candidate credentials carry a cleartext HTTP URL, a non-HTTPS URL, or a blank required identifier.
    // Expected result: validateAndNormalize returns validationError with the dedicated URL or credentials error code.
    test(
      'validateAndNormalize_invalidUrlOrBlankField_returnsValidationError',
      () {
        for (final String rejectedUrl in <String>[
          'http://192.168.1.10:8096',
          'ftp://jellyfin.local',
        ]) {
          final ObjectResult<JellyfinSessionCredentials> invalidUrlResult =
              mapper.validateAndNormalize(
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

        final ObjectResult<JellyfinSessionCredentials> blankTokenResult = mapper
            .validateAndNormalize(
              validCredentials.copyWith(accessToken: '   '),
              ResultActionType.update,
            );

        expect(blankTokenResult.status, ResultStatus.validationError);
        expect(
          blankTokenResult.error?.code,
          OpenfinErrorCodes.invalidServerCredentials,
        );
      },
    );

    // Context: Stored payloads include malformed JSON with a secret token, a forbidden password field, wrong types, or an invalid URL.
    // Expected result: decodeFromJson returns secureCredentialsCorrupted and records only FormatException runtimeType as cause without leaking secrets.
    test(
      'decodeFromJson_malformedOrSchemaInvalidPayloads_returnsRedactedCorruptedFailure',
      () {
        final ObjectResult<JellyfinSessionCredentials?> malformedResult = mapper
            .decodeFromJson('{broken-secret-token-xyz', ResultActionType.fetch);
        expect(malformedResult.isFailure, isTrue);
        expect(
          malformedResult.error?.code,
          OpenfinErrorCodes.secureCredentialsCorrupted,
        );
        expect(malformedResult.error?.cause, FormatException);
        expect(
          '${malformedResult.error?.cause}',
          isNot(contains('secret-token-xyz')),
        );

        const List<String> schemaInvalidPayloads = <String>[
          '{"serverUrl":"https://jellyfin.local","serverId":"s","userId":"u","deviceId":"d","username":"n","accessToken":"t","password":"pw"}',
          '{"serverUrl":"https://jellyfin.local","serverId":42,"userId":"u","deviceId":"d","username":"n","accessToken":"t"}',
          '{"serverUrl":"http://192.168.1.10:8096","serverId":"s","userId":"u","deviceId":"d","username":"n","accessToken":"t"}',
          '{"serverUrl":"ws://jellyfin.local","serverId":"s","userId":"u","deviceId":"d","username":"n","accessToken":"t"}',
        ];

        for (final String invalidPayload in schemaInvalidPayloads) {
          final ObjectResult<JellyfinSessionCredentials?> result = mapper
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

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('ValidateJellyfinSessionRequestTest', () {
    // Context: A ValidateJellyfinSessionRequest holds a live Jellyfin API access token.
    // Expected result: toString() redacts accessToken and never exposes the raw bearer token.
    test('toString_redactsAccessToken', () {
      const String secretToken = 'jf-live-access-token-secret-42';
      const ValidateJellyfinSessionRequest request =
          ValidateJellyfinSessionRequest(
            serverUrl: 'https://jellyfin.example.com',
            accessToken: secretToken,
            deviceId: 'device-uuid-1',
          );

      final String serialized = request.toString();

      expect(serialized, isNot(contains(secretToken)));
      expect(
        serialized,
        contains(
          'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}',
        ),
      );
      expect(serialized, contains('deviceId: device-uuid-1'));
    });
  });
}

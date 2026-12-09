import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('AuthenticateJellyfinRequestTest', () {
    // Context: An AuthenticateJellyfinRequest holds a plaintext user password.
    // Expected result: toString() redacts the password and never exposes the raw secret value.
    test('toString_redactsPassword', () {
      const String secretPassword = 'super-secret-jellyfin-password-99';
      const AuthenticateJellyfinRequest request = AuthenticateJellyfinRequest(
        rawServerUrl: 'https://jellyfin.example.com',
        username: 'alice',
        password: secretPassword,
        deviceId: 'device-uuid-1',
      );

      final String serialized = request.toString();

      expect(serialized, isNot(contains(secretPassword)));
      expect(
        serialized,
        contains(
          'password: ${JellyfinSessionCredentials.redactedSecretPlaceholder}',
        ),
      );
      expect(serialized, contains('username: alice'));
      expect(serialized, contains('deviceId: device-uuid-1'));
    });
  });
}

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('AuthenticateSeerrRequestTest', () {
    // Context: AuthenticateSeerrRequest is converted to a diagnostic string while holding a plaintext user password.
    // Expected result: Password is completely redacted and replaced with the canonical placeholder while non-secret fields remain readable.
    test('toString_redactsPassword', () {
      const String secretPassword = 'super-secret-seerr-password-999';
      const AuthenticateSeerrRequest request = AuthenticateSeerrRequest(
        rawServerUrl: 'https://seerr.example.com:5055/seerr',
        authMode: SeerrAuthMode.jellyfin,
        accountIdentifier: 'alice',
        password: secretPassword,
        correlationId: 'corr-123',
      );

      final String rendered = request.toString();

      expect(rendered, isNot(contains(secretPassword)));
      expect(
        rendered,
        contains(
          'password: ${SeerrSessionCredentials.redactedSecretPlaceholder}',
        ),
      );
      expect(rendered, contains('https://seerr.example.com:5055/seerr'));
      expect(rendered, contains('alice'));
    });
  });
}

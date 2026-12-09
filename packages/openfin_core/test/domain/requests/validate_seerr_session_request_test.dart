import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('ValidateSeerrSessionRequestTest', () {
    // Context: ValidateSeerrSessionRequest is converted to a diagnostic string while holding a connect.sid session cookie.
    // Expected result: Session cookie value is completely redacted and replaced with the canonical placeholder.
    test('toString_redactsSessionCredential', () {
      const String sessionCookie = 'connect.sid=s%3Avery-secret-cookie-value';
      const ValidateSeerrSessionRequest request = ValidateSeerrSessionRequest(
        serverUrl: 'https://seerr.example.com',
        sessionCredential: sessionCookie,
      );

      final String rendered = request.toString();

      expect(rendered, isNot(contains('very-secret-cookie-value')));
      expect(
        rendered,
        contains(
          'sessionCredential: '
          '${SeerrSessionCredentials.redactedSecretPlaceholder}',
        ),
      );
    });
  });
}

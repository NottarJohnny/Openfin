import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('LogoutSeerrRequestTest', () {
    // Context: LogoutSeerrRequest is converted to a diagnostic string while holding a connect.sid session cookie.
    // Expected result: Session cookie value is completely redacted and replaced with the canonical placeholder.
    test('toString_redactsSessionCredential', () {
      const String sessionCookie = 'connect.sid=s%3Alogout-secret-cookie';
      const LogoutSeerrRequest request = LogoutSeerrRequest(
        serverUrl: 'https://seerr.example.com',
        sessionCredential: sessionCookie,
      );

      final String rendered = request.toString();

      expect(rendered, isNot(contains('logout-secret-cookie')));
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

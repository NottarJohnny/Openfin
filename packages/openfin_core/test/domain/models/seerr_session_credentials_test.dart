import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrSessionCredentialsTest', () {
    const SeerrSessionCredentials credentials = SeerrSessionCredentials(
      serverUrl: 'https://seerr.example.com',
      authMode: SeerrAuthMode.jellyfin,
      userId: 'user-7',
      username: 'alice',
      sessionCredential: 'connect.sid=very-secret-cookie',
    );

    // Context: Two records are built from identical field values and then each field is changed in turn.
    // Expected result: Identical records are equal with the same hashCode; any single changed field breaks equality.
    test('equality_sameFields_isValueEqual', () {
      const SeerrSessionCredentials twin = SeerrSessionCredentials(
        serverUrl: 'https://seerr.example.com',
        authMode: SeerrAuthMode.jellyfin,
        userId: 'user-7',
        username: 'alice',
        sessionCredential: 'connect.sid=very-secret-cookie',
      );

      expect(twin, credentials);
      expect(twin.hashCode, credentials.hashCode);
      expect(
        credentials.copyWith(authMode: SeerrAuthMode.local),
        isNot(credentials),
      );
      expect(
        credentials.copyWith(serverUrl: 'https://other.local'),
        isNot(credentials),
      );
      expect(credentials.copyWith(userId: 'user-8'), isNot(credentials));
      expect(credentials.copyWith(username: 'bob'), isNot(credentials));
      expect(credentials.copyWith(sessionCredential: 'x'), isNot(credentials));
    });

    // Context: copyWith switches the authentication mode on an immutable record.
    // Expected result: A new record carries the new mode, the original is untouched, and other fields are kept.
    test('copyWith_authMode_returnsNewRecordKeepingOtherFields', () {
      final SeerrSessionCredentials switched = credentials.copyWith(
        authMode: SeerrAuthMode.local,
      );

      expect(switched.authMode, SeerrAuthMode.local);
      expect(switched.sessionCredential, credentials.sessionCredential);
      expect(switched.userId, credentials.userId);
      expect(credentials.authMode, SeerrAuthMode.jellyfin);
    });

    // Context: A record is converted to text for logs or test diffs.
    // Expected result: The session credential is replaced by `<redacted>` while non-secret identity fields remain visible.
    test('toString_withSessionCredential_redactsSecret', () {
      final String rendered = credentials.toString();

      expect(rendered, isNot(contains('very-secret-cookie')));
      expect(
        rendered,
        contains(SeerrSessionCredentials.redactedSecretPlaceholder),
      );
      expect(SeerrSessionCredentials.redactedSecretPlaceholder, '<redacted>');
      expect(rendered, contains('alice'));
      expect(rendered, contains('https://seerr.example.com'));
    });
  });
}

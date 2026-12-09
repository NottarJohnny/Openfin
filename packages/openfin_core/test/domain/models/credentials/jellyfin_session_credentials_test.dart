import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinSessionCredentialsTest', () {
    const JellyfinSessionCredentials credentials = JellyfinSessionCredentials(
      serverUrl: 'https://jellyfin.example.com',
      serverId: 'server-1',
      userId: 'user-1',
      deviceId: 'device-1',
      username: 'alice',
      accessToken: 'super-secret-access-token',
    );

    // Context: Two records are built from identical field values.
    // Expected result: They are equal, share a hashCode, and differ once any single field changes.
    test('equality_sameFields_isValueEqual', () {
      const JellyfinSessionCredentials twin = JellyfinSessionCredentials(
        serverUrl: 'https://jellyfin.example.com',
        serverId: 'server-1',
        userId: 'user-1',
        deviceId: 'device-1',
        username: 'alice',
        accessToken: 'super-secret-access-token',
      );

      expect(twin, credentials);
      expect(twin.hashCode, credentials.hashCode);
      expect(
        credentials.copyWith(accessToken: 'other-token'),
        isNot(credentials),
      );
      expect(
        credentials.copyWith(serverUrl: 'https://other.local'),
        isNot(credentials),
      );
      expect(credentials.copyWith(serverId: 'server-2'), isNot(credentials));
      expect(credentials.copyWith(userId: 'user-2'), isNot(credentials));
      expect(credentials.copyWith(deviceId: 'device-2'), isNot(credentials));
      expect(credentials.copyWith(username: 'bob'), isNot(credentials));
    });

    // Context: copyWith replaces only the access token on an immutable record.
    // Expected result: A new record carries the new token, the original is untouched, and other fields are kept.
    test('copyWith_singleField_returnsNewRecordKeepingOtherFields', () {
      final JellyfinSessionCredentials refreshed = credentials.copyWith(
        accessToken: 'rotated-token',
      );

      expect(refreshed.accessToken, 'rotated-token');
      expect(refreshed.serverUrl, credentials.serverUrl);
      expect(refreshed.serverId, credentials.serverId);
      expect(refreshed.userId, credentials.userId);
      expect(refreshed.deviceId, credentials.deviceId);
      expect(refreshed.username, credentials.username);
      expect(credentials.accessToken, 'super-secret-access-token');
    });

    // Context: A record is converted to text for logs or test diffs.
    // Expected result: The access token is replaced by `<redacted>` while non-secret identity fields remain visible.
    test('toString_withAccessToken_redactsSecret', () {
      final String rendered = credentials.toString();

      expect(rendered, isNot(contains('super-secret-access-token')));
      expect(
        rendered,
        contains(JellyfinSessionCredentials.redactedSecretPlaceholder),
      );
      expect(
        JellyfinSessionCredentials.redactedSecretPlaceholder,
        '<redacted>',
      );
      expect(rendered, contains('alice'));
      expect(rendered, contains('https://jellyfin.example.com'));
    });
  });
}

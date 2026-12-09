import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('GetJellyfinSeriesRequestTest', () {
    // Context: A GetJellyfinSeriesRequest containing a live Jellyfin bearer accessToken is formatted via toString().
    // Expected result: Redacts the raw accessToken with JellyfinSessionCredentials.redactedSecretPlaceholder while preserving non-secret diagnostics.
    test('toString_redactsAccessToken', () {
      const String secretToken = 'jf-live-series-secret-token-654321';
      const GetJellyfinSeriesRequest request = GetJellyfinSeriesRequest(
        serverUrl: 'https://jellyfin.example.com',
        userId: 'user-42',
        deviceId: 'device-001',
        accessToken: secretToken,
        libraryId: 'lib-tv',
        searchQuery: 'Severance',
        page: 2,
      );

      final String serialized = request.toString();

      expect(serialized, isNot(contains(secretToken)));
      expect(
        serialized,
        contains(
          'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}',
        ),
      );
      expect(serialized, contains('serverUrl: https://jellyfin.example.com'));
      expect(serialized, contains('libraryId: lib-tv'));
      expect(serialized, contains('searchQuery: Severance'));
    });

    // Context: A GetJellyfinSeriesRequest is constructed with zero or negative page / pageSize values.
    // Expected result: hasValidPagination returns false for non-positive values and true for strictly positive values.
    test('hasValidPagination_nonPositiveValues_returnsFalse', () {
      const GetJellyfinSeriesRequest zeroPage = GetJellyfinSeriesRequest(
        serverUrl: 'https://jellyfin.example.com',
        userId: 'user-42',
        deviceId: 'device-001',
        accessToken: 'token',
        page: 0,
      );
      const GetJellyfinSeriesRequest zeroPageSize = GetJellyfinSeriesRequest(
        serverUrl: 'https://jellyfin.example.com',
        userId: 'user-42',
        deviceId: 'device-001',
        accessToken: 'token',
        pageSize: 0,
      );
      const GetJellyfinSeriesRequest negativePage = GetJellyfinSeriesRequest(
        serverUrl: 'https://jellyfin.example.com',
        userId: 'user-42',
        deviceId: 'device-001',
        accessToken: 'token',
        page: -1,
      );
      const GetJellyfinSeriesRequest valid = GetJellyfinSeriesRequest(
        serverUrl: 'https://jellyfin.example.com',
        userId: 'user-42',
        deviceId: 'device-001',
        accessToken: 'token',
      );

      expect(zeroPage.hasValidPagination, isFalse);
      expect(zeroPageSize.hasValidPagination, isFalse);
      expect(negativePage.hasValidPagination, isFalse);
      expect(valid.hasValidPagination, isTrue);
      expect(valid.page, 1);
      expect(valid.pageSize, GetJellyfinSeriesRequest.defaultSeriesPageSize);
    });
  });
}

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrAuthModeTest', () {
    // Context: Every enum value is serialized through storageValue and parsed back.
    // Expected result: tryFromStorageValue returns the identical enum value.
    test('tryFromStorageValue_storageValueRoundTrip_returnsSameMode', () {
      for (final SeerrAuthMode authMode in SeerrAuthMode.values) {
        expect(
          SeerrAuthMode.tryFromStorageValue(authMode.storageValue),
          authMode,
        );
      }
      expect(SeerrAuthMode.jellyfin.storageValue, 'jellyfin');
      expect(SeerrAuthMode.local.storageValue, 'local');
    });

    // Context: Stored values differ in case or carry surrounding whitespace.
    // Expected result: Parsing is case-insensitive and trims whitespace.
    test('tryFromStorageValue_mixedCaseAndWhitespace_returnsMode', () {
      expect(
        SeerrAuthMode.tryFromStorageValue('  LOCAL '),
        SeerrAuthMode.local,
      );
      expect(
        SeerrAuthMode.tryFromStorageValue('Jellyfin'),
        SeerrAuthMode.jellyfin,
      );
    });

    // Context: The stored value is null, blank, or unknown.
    // Expected result: Parsing returns null instead of throwing.
    test('tryFromStorageValue_nullBlankOrUnknown_returnsNull', () {
      expect(SeerrAuthMode.tryFromStorageValue(null), isNull);
      expect(SeerrAuthMode.tryFromStorageValue(''), isNull);
      expect(SeerrAuthMode.tryFromStorageValue('   '), isNull);
      expect(SeerrAuthMode.tryFromStorageValue('oauth'), isNull);
    });
  });
}

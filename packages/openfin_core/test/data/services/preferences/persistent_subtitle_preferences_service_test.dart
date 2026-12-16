import 'dart:convert';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_key_value_store.dart';

void main() {
  group('PersistentSubtitlePreferencesServiceTest', () {
    // Context: LocalKeyValueStore has no stored subtitle preferences payload yet.
    // Expected result: getSubtitlePreferences succeeds with SubtitleAppearancePreferences.defaults.
    test('getSubtitlePreferences_emptyStore_returnsDefaults', () async {
      final PersistentSubtitlePreferencesService service =
          PersistentSubtitlePreferencesService(
            keyValueStore: InMemoryKeyValueStore(),
          );

      final ObjectResult<SubtitleAppearancePreferences> result = await service
          .getSubtitlePreferences(const GetSubtitlePreferencesRequest());

      expect(result.isSuccess, isTrue);
      expect(result.status, ResultStatus.success);
      expect(result.data, SubtitleAppearancePreferences.defaults);
      expect(result.error, isNull);
    });

    // Context: Valid subtitle appearance fields are updated and then read back by a fresh service instance.
    // Expected result: Updated values are persisted to storage and hydrated identically across instances.
    test(
      'updateSubtitlePreferences_validPayload_persistsAndReloadsValues',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentSubtitlePreferencesService writer =
            PersistentSubtitlePreferencesService(keyValueStore: store);

        final ObjectResult<SubtitleAppearancePreferences> updateResult =
            await writer.updateSubtitlePreferences(
              const UpdateSubtitlePreferencesRequest(
                showBackground: false,
                backgroundOpacity: 0.4,
                fontSize: 30.0,
              ),
            );

        expect(updateResult.isSuccess, isTrue);
        expect(updateResult.status, ResultStatus.success);
        expect(
          updateResult.data,
          const SubtitleAppearancePreferences(
            showBackground: false,
            backgroundOpacity: 0.4,
            fontSize: 30.0,
          ),
        );

        final PersistentSubtitlePreferencesService reader =
            PersistentSubtitlePreferencesService(keyValueStore: store);
        final ObjectResult<SubtitleAppearancePreferences> readResult =
            await reader.getSubtitlePreferences(
              const GetSubtitlePreferencesRequest(),
            );

        expect(readResult.isSuccess, isTrue);
        expect(readResult.status, ResultStatus.success);
        expect(readResult.data, updateResult.data);
      },
    );

    // Context: resetSubtitlePreferences is invoked after custom values were persisted.
    // Expected result: Persisted preferences revert to SubtitleAppearancePreferences.defaults.
    test(
      'resetSubtitlePreferences_afterCustomUpdate_restoresDefaults',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentSubtitlePreferencesService service =
            PersistentSubtitlePreferencesService(keyValueStore: store);

        await service.updateSubtitlePreferences(
          const UpdateSubtitlePreferencesRequest(
            showBackground: false,
            backgroundOpacity: 0.2,
            fontSize: 36.0,
          ),
        );

        final ObjectResult<SubtitleAppearancePreferences> resetResult =
            await service.resetSubtitlePreferences(
              const ResetSubtitlePreferencesRequest(),
            );

        expect(resetResult.isSuccess, isTrue);
        expect(resetResult.data, SubtitleAppearancePreferences.defaults);

        final PersistentSubtitlePreferencesService freshReader =
            PersistentSubtitlePreferencesService(keyValueStore: store);
        final ObjectResult<SubtitleAppearancePreferences> reloaded =
            await freshReader.getSubtitlePreferences(
              const GetSubtitlePreferencesRequest(),
            );
        expect(reloaded.data, SubtitleAppearancePreferences.defaults);
      },
    );

    // Context: UpdateSubtitlePreferencesRequest specifies no fields to update.
    // Expected result: Returns validationError with OpenfinErrorCodes.emptySubtitlePreferencesUpdate.
    test(
      'updateSubtitlePreferences_emptyRequest_returnsValidationError',
      () async {
        final PersistentSubtitlePreferencesService service =
            PersistentSubtitlePreferencesService(
              keyValueStore: InMemoryKeyValueStore(),
            );

        final ObjectResult<SubtitleAppearancePreferences> result = await service
            .updateSubtitlePreferences(
              const UpdateSubtitlePreferencesRequest(),
            );

        expect(result.isSuccess, isFalse);
        expect(result.status, ResultStatus.validationError);
        expect(
          result.error?.code,
          OpenfinErrorCodes.emptySubtitlePreferencesUpdate,
        );
      },
    );

    // Context: UpdateSubtitlePreferencesRequest passes out-of-range backgroundOpacity or fontSize values.
    // Expected result: Both requests fail with validationError and OpenfinErrorCodes.invalidSubtitlePreferences.
    test(
      'updateSubtitlePreferences_outOfRangeValues_returnsValidationError',
      () async {
        final PersistentSubtitlePreferencesService service =
            PersistentSubtitlePreferencesService(
              keyValueStore: InMemoryKeyValueStore(),
            );

        final ObjectResult<SubtitleAppearancePreferences> badOpacity =
            await service.updateSubtitlePreferences(
              const UpdateSubtitlePreferencesRequest(backgroundOpacity: 1.5),
            );
        final ObjectResult<SubtitleAppearancePreferences> badFontSize =
            await service.updateSubtitlePreferences(
              const UpdateSubtitlePreferencesRequest(fontSize: 10.0),
            );

        expect(badOpacity.isSuccess, isFalse);
        expect(badOpacity.status, ResultStatus.validationError);
        expect(
          badOpacity.error?.code,
          OpenfinErrorCodes.invalidSubtitlePreferences,
        );

        expect(badFontSize.isSuccess, isFalse);
        expect(badFontSize.status, ResultStatus.validationError);
        expect(
          badFontSize.error?.code,
          OpenfinErrorCodes.invalidSubtitlePreferences,
        );
      },
    );

    // Context: Persisted JSON payload is malformed or contains invalid types/ranges.
    // Expected result: getSubtitlePreferences recovers to defaults with ResultStatus.partialSuccess and preferencesStorageCorrupted error.
    test(
      'getSubtitlePreferences_corruptedPayload_recoversDefaultsWithPartialSuccess',
      () async {
        final InMemoryKeyValueStore malformedStore = InMemoryKeyValueStore(
          initialEntries: const <String, String>{
            OpenfinStorageKeys.subtitlePreferences: '{invalid-json',
          },
        );
        final PersistentSubtitlePreferencesService malformedService =
            PersistentSubtitlePreferencesService(keyValueStore: malformedStore);

        final ObjectResult<SubtitleAppearancePreferences> malformedResult =
            await malformedService.getSubtitlePreferences(
              const GetSubtitlePreferencesRequest(),
            );

        expect(malformedResult.isSuccess, isTrue);
        expect(malformedResult.status, ResultStatus.partialSuccess);
        expect(malformedResult.data, SubtitleAppearancePreferences.defaults);
        expect(
          malformedResult.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );

        final InMemoryKeyValueStore invalidRangeStore = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.subtitlePreferences: jsonEncode(
              const <String, Object>{
                'showBackground': true,
                'backgroundOpacity': 2.0,
                'fontSize': 24.0,
              },
            ),
          },
        );
        final PersistentSubtitlePreferencesService invalidRangeService =
            PersistentSubtitlePreferencesService(
              keyValueStore: invalidRangeStore,
            );

        final ObjectResult<SubtitleAppearancePreferences> invalidRangeResult =
            await invalidRangeService.getSubtitlePreferences(
              const GetSubtitlePreferencesRequest(),
            );

        expect(invalidRangeResult.isSuccess, isTrue);
        expect(invalidRangeResult.status, ResultStatus.partialSuccess);
        expect(invalidRangeResult.data, SubtitleAppearancePreferences.defaults);
        expect(
          invalidRangeResult.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
      },
    );

    // Context: The underlying LocalKeyValueStore throws on write.
    // Expected result: updateSubtitlePreferences returns a failure with preferencesStorageWriteFailed.
    test('updateSubtitlePreferences_writeFailure_returnsFailure', () async {
      final PersistentSubtitlePreferencesService service =
          PersistentSubtitlePreferencesService(
            keyValueStore: ThrowingKeyValueStore(throwOnWrite: true),
          );

      final ObjectResult<SubtitleAppearancePreferences> result = await service
          .updateSubtitlePreferences(
            const UpdateSubtitlePreferencesRequest(fontSize: 26.0),
          );

      expect(result.isSuccess, isFalse);
      expect(
        result.error?.code,
        OpenfinErrorCodes.preferencesStorageWriteFailed,
      );
    });
  });
}

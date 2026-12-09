import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_key_value_store.dart';

void main() {
  group('PersistentLanguagePreferenceServiceTest', () {
    // Context: Storage has no saved language preference yet.
    // Expected result: getLanguagePreference returns OpenfinLanguagePreference.system with success status.
    test('getLanguagePreference_emptyStorage_returnsSystem', () async {
      final PersistentLanguagePreferenceService service =
          PersistentLanguagePreferenceService(
            keyValueStore: InMemoryKeyValueStore(),
          );

      final ObjectResult<OpenfinLanguagePreference> result = await service
          .getLanguagePreference(const GetLanguagePreferenceRequest());

      expect(result.isSuccess, isTrue);
      expect(result.status, ResultStatus.success);
      expect(result.data, OpenfinLanguagePreference.system);
    });

    // Context: User updates language preference to French and restarts with a new service instance sharing the same store.
    // Expected result: updateLanguagePreference persists "fr" and the new instance hydrates OpenfinLanguagePreference.french.
    test('updateLanguagePreference_french_persistsAcrossRestarts', () async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final PersistentLanguagePreferenceService service =
          PersistentLanguagePreferenceService(keyValueStore: store);

      final ObjectResult<OpenfinLanguagePreference> updateResult = await service
          .updateLanguagePreference(
            const UpdateLanguagePreferenceRequest(
              languagePreference: OpenfinLanguagePreference.french,
            ),
          );

      expect(updateResult.isSuccess, isTrue);
      expect(updateResult.data, OpenfinLanguagePreference.french);

      final PersistentLanguagePreferenceService restartedService =
          PersistentLanguagePreferenceService(keyValueStore: store);
      final ObjectResult<OpenfinLanguagePreference> reloadedResult =
          await restartedService.getLanguagePreference(
            const GetLanguagePreferenceRequest(),
          );

      expect(reloadedResult.isSuccess, isTrue);
      expect(reloadedResult.data, OpenfinLanguagePreference.french);
    });

    // Context: Language preference was customized to English and resetLanguagePreference is invoked.
    // Expected result: Clears stored preference and returns OpenfinLanguagePreference.system.
    test('resetLanguagePreference_afterUpdate_restoresSystem', () async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final PersistentLanguagePreferenceService service =
          PersistentLanguagePreferenceService(keyValueStore: store);

      await service.updateLanguagePreference(
        const UpdateLanguagePreferenceRequest(
          languagePreference: OpenfinLanguagePreference.english,
        ),
      );

      final ObjectResult<OpenfinLanguagePreference> resetResult = await service
          .resetLanguagePreference(const ResetLanguagePreferenceRequest());

      expect(resetResult.isSuccess, isTrue);
      expect(resetResult.data, OpenfinLanguagePreference.system);
      expect(
        await store.readString(OpenfinStorageKeys.languagePreference),
        isNull,
      );
    });

    // Context: Storage contains an unrecognized language code ("zz") or throws on read.
    // Expected result: Recovers safely to OpenfinLanguagePreference.system with ResultStatus.partialSuccess and preferencesStorageCorrupted.
    test(
      'getLanguagePreference_corruptedOrUnreadable_recoversToSystem',
      () async {
        final PersistentLanguagePreferenceService invalidValueService =
            PersistentLanguagePreferenceService(
              keyValueStore: InMemoryKeyValueStore(
                initialEntries: const <String, String>{
                  OpenfinStorageKeys.languagePreference: 'zz',
                },
              ),
            );

        final ObjectResult<OpenfinLanguagePreference> invalidResult =
            await invalidValueService.getLanguagePreference(
              const GetLanguagePreferenceRequest(),
            );

        expect(invalidResult.isSuccess, isTrue);
        expect(invalidResult.status, ResultStatus.partialSuccess);
        expect(invalidResult.data, OpenfinLanguagePreference.system);
        expect(
          invalidResult.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );

        final PersistentLanguagePreferenceService readFailureService =
            PersistentLanguagePreferenceService(
              keyValueStore: ThrowingKeyValueStore(throwOnRead: true),
            );
        final ObjectResult<OpenfinLanguagePreference> readFailureResult =
            await readFailureService.getLanguagePreference(
              const GetLanguagePreferenceRequest(),
            );

        expect(readFailureResult.isSuccess, isTrue);
        expect(readFailureResult.status, ResultStatus.partialSuccess);
        expect(readFailureResult.data, OpenfinLanguagePreference.system);
      },
    );

    // Context: Storage throws when attempting to persist a language preference.
    // Expected result: updateLanguagePreference returns failure with preferencesStorageWriteFailed.
    test(
      'updateLanguagePreference_storageWriteThrows_returnsWriteFailedError',
      () async {
        final PersistentLanguagePreferenceService service =
            PersistentLanguagePreferenceService(
              keyValueStore: ThrowingKeyValueStore(throwOnWrite: true),
            );

        final ObjectResult<OpenfinLanguagePreference> result = await service
            .updateLanguagePreference(
              const UpdateLanguagePreferenceRequest(
                languagePreference: OpenfinLanguagePreference.french,
              ),
            );

        expect(result.isFailure, isTrue);
        expect(
          result.error?.code,
          OpenfinErrorCodes.preferencesStorageWriteFailed,
        );
      },
    );
  });
}

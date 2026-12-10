import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_key_value_store.dart';

void main() {
  group('PersistentMediaDetailPreferencesServiceTest', () {
    // Context: LocalKeyValueStore has no saved Media Detail preferences payload.
    // Expected result: getMediaDetailPreferences returns all 10 pill toggles enabled with ResultStatus.success.
    test(
      'getMediaDetailPreferences_emptyStore_returnsAllEnabledDefaults',
      () async {
        final PersistentMediaDetailPreferencesService service =
            PersistentMediaDetailPreferencesService(
              keyValueStore: InMemoryKeyValueStore(),
            );

        final ObjectResult<MediaDetailDisplayPreferences> result = await service
            .getMediaDetailPreferences(
              const GetMediaDetailPreferencesRequest(),
            );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.success);
        expect(result.data, MediaDetailDisplayPreferences.defaults);
        expect(result.data?.showReleaseYear, isTrue);
        expect(result.data?.showRuntimeOrSeasons, isTrue);
        expect(result.data?.showRating, isTrue);
        expect(result.data?.showContentRating, isTrue);
        expect(result.data?.showStatus, isTrue);
        expect(result.data?.showGenres, isTrue);
        expect(result.data?.showVideoQuality, isTrue);
        expect(result.data?.showAudioQuality, isTrue);
        expect(result.data?.showAudioLanguages, isTrue);
        expect(result.data?.showSubtitleLanguages, isTrue);
      },
    );

    // Context: Audio languages toggle is disabled while subtitle languages remains enabled, then re-read from a fresh service instance.
    // Expected result: Audio and subtitle language toggles persist independently across restarts without affecting each other.
    test(
      'updateMediaDetailPreferences_audioAndSubtitleIndependent_persistsSeparately',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentMediaDetailPreferencesService service =
            PersistentMediaDetailPreferencesService(keyValueStore: store);

        final ObjectResult<MediaDetailDisplayPreferences> disableAudio =
            await service.updateMediaDetailPreferences(
              const UpdateMediaDetailPreferencesRequest(
                showAudioLanguages: false,
              ),
            );

        expect(disableAudio.isSuccess, isTrue);
        expect(disableAudio.data?.showAudioLanguages, isFalse);
        expect(disableAudio.data?.showSubtitleLanguages, isTrue);

        final PersistentMediaDetailPreferencesService restartedService =
            PersistentMediaDetailPreferencesService(keyValueStore: store);
        final ObjectResult<MediaDetailDisplayPreferences> reloaded =
            await restartedService.getMediaDetailPreferences(
              const GetMediaDetailPreferencesRequest(),
            );

        expect(reloaded.isSuccess, isTrue);
        expect(reloaded.data?.showAudioLanguages, isFalse);
        expect(reloaded.data?.showSubtitleLanguages, isTrue);

        final ObjectResult<MediaDetailDisplayPreferences> flipSubtitles =
            await restartedService.updateMediaDetailPreferences(
              const UpdateMediaDetailPreferencesRequest(
                showAudioLanguages: true,
                showSubtitleLanguages: false,
              ),
            );

        expect(flipSubtitles.isSuccess, isTrue);
        expect(flipSubtitles.data?.showAudioLanguages, isTrue);
        expect(flipSubtitles.data?.showSubtitleLanguages, isFalse);
      },
    );

    // Context: UpdateMediaDetailPreferencesRequest is submitted with no fields specified.
    // Expected result: Returns ResultStatus.validationError with emptyMediaDetailPreferencesUpdate without writing to storage.
    test(
      'updateMediaDetailPreferences_noChanges_returnsValidationFailure',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentMediaDetailPreferencesService service =
            PersistentMediaDetailPreferencesService(keyValueStore: store);

        final ObjectResult<MediaDetailDisplayPreferences> result = await service
            .updateMediaDetailPreferences(
              const UpdateMediaDetailPreferencesRequest(),
            );

        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.validationError);
        expect(
          result.error?.code,
          OpenfinErrorCodes.emptyMediaDetailPreferencesUpdate,
        );
        expect(
          await store.readString(OpenfinStorageKeys.mediaDetailPreferences),
          isNull,
        );
      },
    );

    // Context: Persisted Media Detail preferences JSON is malformed or contains non-boolean values.
    // Expected result: Recovers gracefully to MediaDetailDisplayPreferences.defaults with ResultStatus.partialSuccess and preferencesStorageCorrupted.
    test(
      'getMediaDetailPreferences_corruptedJson_recoversDefaultsWithError',
      () async {
        final PersistentMediaDetailPreferencesService malformedService =
            PersistentMediaDetailPreferencesService(
              keyValueStore: InMemoryKeyValueStore(
                initialEntries: const <String, String>{
                  OpenfinStorageKeys.mediaDetailPreferences: '{not-valid-json',
                },
              ),
            );

        final ObjectResult<MediaDetailDisplayPreferences> malformedResult =
            await malformedService.getMediaDetailPreferences(
              const GetMediaDetailPreferencesRequest(),
            );

        expect(malformedResult.isSuccess, isTrue);
        expect(malformedResult.status, ResultStatus.partialSuccess);
        expect(malformedResult.data, MediaDetailDisplayPreferences.defaults);
        expect(
          malformedResult.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );

        final PersistentMediaDetailPreferencesService badTypeService =
            PersistentMediaDetailPreferencesService(
              keyValueStore: InMemoryKeyValueStore(
                initialEntries: const <String, String>{
                  OpenfinStorageKeys.mediaDetailPreferences:
                      '{"showAudioLanguages":"yes"}',
                },
              ),
            );

        final ObjectResult<MediaDetailDisplayPreferences> badTypeResult =
            await badTypeService.getMediaDetailPreferences(
              const GetMediaDetailPreferencesRequest(),
            );

        expect(badTypeResult.isSuccess, isTrue);
        expect(badTypeResult.status, ResultStatus.partialSuccess);
        expect(badTypeResult.data, MediaDetailDisplayPreferences.defaults);
        expect(
          badTypeResult.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
      },
    );

    // Context: Several toggles are disabled and resetMediaDetailPreferences is invoked.
    // Expected result: Restores all 10 pill toggles to true and persists defaults to storage.
    test('resetMediaDetailPreferences_restoresAllTenTogglesTrue', () async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final PersistentMediaDetailPreferencesService service =
          PersistentMediaDetailPreferencesService(keyValueStore: store);

      await service.updateMediaDetailPreferences(
        const UpdateMediaDetailPreferencesRequest(
          showReleaseYear: false,
          showGenres: false,
          showVideoQuality: false,
          showAudioLanguages: false,
          showSubtitleLanguages: false,
        ),
      );

      final ObjectResult<MediaDetailDisplayPreferences> resetResult =
          await service.resetMediaDetailPreferences(
            const ResetMediaDetailPreferencesRequest(),
          );

      expect(resetResult.isSuccess, isTrue);
      expect(resetResult.data, MediaDetailDisplayPreferences.defaults);

      final PersistentMediaDetailPreferencesService restartedService =
          PersistentMediaDetailPreferencesService(keyValueStore: store);
      final ObjectResult<MediaDetailDisplayPreferences> reloaded =
          await restartedService.getMediaDetailPreferences(
            const GetMediaDetailPreferencesRequest(),
          );

      expect(reloaded.isSuccess, isTrue);
      expect(reloaded.data, MediaDetailDisplayPreferences.defaults);
    });

    // Context: LocalKeyValueStore throws when persisting Media Detail preferences.
    // Expected result: updateMediaDetailPreferences returns failure with preferencesStorageWriteFailed.
    test(
      'updateMediaDetailPreferences_storageWriteThrows_returnsWriteFailedError',
      () async {
        final PersistentMediaDetailPreferencesService service =
            PersistentMediaDetailPreferencesService(
              keyValueStore: ThrowingKeyValueStore(throwOnWrite: true),
            );

        final ObjectResult<MediaDetailDisplayPreferences> result = await service
            .updateMediaDetailPreferences(
              const UpdateMediaDetailPreferencesRequest(showGenres: false),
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

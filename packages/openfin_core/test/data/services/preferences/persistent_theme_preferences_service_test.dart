import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_key_value_store.dart';

void main() {
  group('PersistentThemePreferencesServiceTest', () {
    // Context: Storage has no saved theme preferences.
    // Expected result: getThemePreferences returns OpenfinThemePreferences.defaultPreferences with success status.
    test('getThemePreferences_emptyStorage_returnsDefaults', () async {
      final PersistentThemePreferencesService service =
          PersistentThemePreferencesService(
            keyValueStore: InMemoryKeyValueStore(),
          );

      final ObjectResult<OpenfinThemePreferences> result = await service
          .getThemePreferences(const GetThemePreferencesRequest());

      expect(result.isSuccess, isTrue);
      expect(result.status, ResultStatus.success);
      expect(result.data, OpenfinThemePreferences.defaultPreferences);
    });

    // Context: Theme mode, accent colors, and reducedTransparency are updated and reloaded in a fresh service instance.
    // Expected result: All updated fields persist in storage and hydrate identically after restart.
    test(
      'updateThemePreferences_validChanges_persistsAcrossRestarts',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentThemePreferencesService service =
            PersistentThemePreferencesService(keyValueStore: store);

        final ObjectResult<OpenfinThemePreferences> updateResult = await service
            .updateThemePreferences(
              const UpdateThemePreferencesRequest(
                themeMode: OpenfinThemeMode.light,
                primaryColorValue: 0xFF1D4ED8,
                secondaryColorValue: 0xFF0D9488,
                tertiaryColorValue: 0xFFD97706,
                reducedTransparency: true,
              ),
            );

        expect(updateResult.isSuccess, isTrue);

        final PersistentThemePreferencesService restartedService =
            PersistentThemePreferencesService(keyValueStore: store);
        final ObjectResult<OpenfinThemePreferences> reloadedResult =
            await restartedService.getThemePreferences(
              const GetThemePreferencesRequest(),
            );

        expect(reloadedResult.isSuccess, isTrue);
        expect(reloadedResult.data?.themeMode, OpenfinThemeMode.light);
        expect(
          reloadedResult.data?.accentPalette.primaryColorValue,
          0xFF1D4ED8,
        );
        expect(
          reloadedResult.data?.accentPalette.secondaryColorValue,
          0xFF0D9488,
        );
        expect(
          reloadedResult.data?.accentPalette.tertiaryColorValue,
          0xFFD97706,
        );
        expect(reloadedResult.data?.reducedTransparency, isTrue);
      },
    );

    // Context: An update request has no fields set or includes a non-opaque ARGB color.
    // Expected result: Returns validationError atomically without mutating persisted preferences.
    test(
      'updateThemePreferences_invalidInputs_returnsValidationError',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentThemePreferencesService service =
            PersistentThemePreferencesService(keyValueStore: store);

        final ObjectResult<OpenfinThemePreferences> emptyResult = await service
            .updateThemePreferences(const UpdateThemePreferencesRequest());
        expect(emptyResult.isFailure, isTrue);
        expect(emptyResult.status, ResultStatus.validationError);
        expect(
          emptyResult.error?.code,
          OpenfinErrorCodes.emptyThemePreferencesUpdate,
        );

        final ObjectResult<OpenfinThemePreferences> nonOpaqueResult =
            await service.updateThemePreferences(
              const UpdateThemePreferencesRequest(
                themeMode: OpenfinThemeMode.dark,
                primaryColorValue: 0x801D4ED8,
              ),
            );
        expect(nonOpaqueResult.isFailure, isTrue);
        expect(nonOpaqueResult.status, ResultStatus.validationError);
        expect(
          nonOpaqueResult.error?.code,
          OpenfinErrorCodes.invalidAccentColor,
        );
        expect(
          await store.readString(OpenfinStorageKeys.themePreferences),
          isNull,
        );
      },
    );

    // Context: User updates reducedTransparency and theme mode, then performs a partial reset of accent palette only, followed by a full reset.
    // Expected result: Partial reset preserves untouched fields; full reset restores all defaults.
    test(
      'resetThemePreferences_partialAndFull_updatesRequestedFields',
      () async {
        final PersistentThemePreferencesService service =
            PersistentThemePreferencesService(
              keyValueStore: InMemoryKeyValueStore(),
            );

        await service.updateThemePreferences(
          const UpdateThemePreferencesRequest(
            themeMode: OpenfinThemeMode.dark,
            primaryColorValue: 0xFF1D4ED8,
          ),
        );
        await service.updateReducedTransparency(
          const UpdateReducedTransparencyRequest(reducedTransparency: true),
        );

        final ObjectResult<OpenfinThemePreferences> partialReset = await service
            .resetThemePreferences(
              const ResetThemePreferencesRequest(
                resetThemeMode: false,
                resetReducedTransparency: false,
              ),
            );

        expect(partialReset.isSuccess, isTrue);
        expect(partialReset.data?.themeMode, OpenfinThemeMode.dark);
        expect(partialReset.data?.reducedTransparency, isTrue);
        expect(
          partialReset.data?.accentPalette,
          OpenfinThemePreferences.defaultPreferences.accentPalette,
        );

        final ObjectResult<OpenfinThemePreferences> fullReset = await service
            .resetThemePreferences(const ResetThemePreferencesRequest());

        expect(fullReset.isSuccess, isTrue);
        expect(fullReset.data, OpenfinThemePreferences.defaultPreferences);
      },
    );

    // Context: Storage contains corrupted JSON or invalid color values.
    // Expected result: getThemePreferences recovers safely to defaults with ResultStatus.partialSuccess and preferencesStorageCorrupted.
    test(
      'getThemePreferences_corruptedPayload_recoversWithPartialSuccess',
      () async {
        final PersistentThemePreferencesService service =
            PersistentThemePreferencesService(
              keyValueStore: InMemoryKeyValueStore(
                initialEntries: const <String, String>{
                  OpenfinStorageKeys.themePreferences: '{broken',
                },
              ),
            );

        final ObjectResult<OpenfinThemePreferences> result = await service
            .getThemePreferences(const GetThemePreferencesRequest());

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.partialSuccess);
        expect(result.data, OpenfinThemePreferences.defaultPreferences);
        expect(
          result.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
      },
    );

    // Context: Storage throws on write when persisting theme preferences.
    // Expected result: updateReducedTransparency returns failure with preferencesStorageWriteFailed.
    test(
      'updateReducedTransparency_storageWriteThrows_returnsWriteFailedError',
      () async {
        final PersistentThemePreferencesService service =
            PersistentThemePreferencesService(
              keyValueStore: ThrowingKeyValueStore(throwOnWrite: true),
            );

        final ObjectResult<OpenfinThemePreferences> result = await service
            .updateReducedTransparency(
              const UpdateReducedTransparencyRequest(reducedTransparency: true),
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

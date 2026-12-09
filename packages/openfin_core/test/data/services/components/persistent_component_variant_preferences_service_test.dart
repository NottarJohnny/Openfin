import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_key_value_store.dart';

void main() {
  group('PersistentComponentVariantPreferencesServiceTest', () {
    // Context: Local storage contains no persisted component variant preferences yet.
    // Expected result: Returns success with ComponentVariantPreferences.empty and no error.
    test(
      'getComponentVariantPreferences_emptyStore_returnsEmptyPreferences',
      () async {
        final PersistentComponentVariantPreferencesService service =
            PersistentComponentVariantPreferencesService(
              keyValueStore: InMemoryKeyValueStore(),
            );

        final ObjectResult<ComponentVariantPreferences> result = await service
            .getComponentVariantPreferences(
              const GetComponentVariantPreferencesRequest(),
            );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.success);
        expect(result.error, isNull);
        expect(result.actionType, ResultActionType.fetch);
        expect(result.data, ComponentVariantPreferences.empty);
      },
    );

    // Context: A valid slotId and variantId are persisted through selectComponentVariant.
    // Expected result: Returns success and a fresh service instance reloads the persisted selection.
    test('selectComponentVariant_validSelection_persistsAndReloads', () async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final PersistentComponentVariantPreferencesService service =
          PersistentComponentVariantPreferencesService(keyValueStore: store);

      final ObjectResult<ComponentVariantPreferences> updateResult =
          await service.selectComponentVariant(
            const SelectComponentVariantRequest(
              slotId: ComponentSlotIds.mediaCarousel,
              variantId: ComponentVariantIds.carouselSpotlightBackdrop,
            ),
          );

      expect(updateResult.isSuccess, isTrue);
      expect(updateResult.status, ResultStatus.success);
      expect(updateResult.actionType, ResultActionType.update);
      expect(
        updateResult.data?.selectedVariantIdForSlot(
          ComponentSlotIds.mediaCarousel,
        ),
        ComponentVariantIds.carouselSpotlightBackdrop,
      );

      final PersistentComponentVariantPreferencesService reloadedService =
          PersistentComponentVariantPreferencesService(keyValueStore: store);
      final ObjectResult<ComponentVariantPreferences> reloadResult =
          await reloadedService.getComponentVariantPreferences(
            const GetComponentVariantPreferencesRequest(),
          );

      expect(reloadResult.status, ResultStatus.success);
      expect(
        reloadResult.data?.selectedVariantIdForSlot(
          ComponentSlotIds.mediaCarousel,
        ),
        ComponentVariantIds.carouselSpotlightBackdrop,
      );
    });

    // Context: selectComponentVariant is called with a whitespace-only slotId.
    // Expected result: Returns validationError with OpenfinErrorCodes.invalidComponentSlotId.
    test('selectComponentVariant_blankSlotId_returnsValidationError', () async {
      final PersistentComponentVariantPreferencesService service =
          PersistentComponentVariantPreferencesService(
            keyValueStore: InMemoryKeyValueStore(),
          );

      final ObjectResult<ComponentVariantPreferences> result = await service
          .selectComponentVariant(
            const SelectComponentVariantRequest(
              slotId: '   ',
              variantId: ComponentVariantIds.carouselSpotlightBackdrop,
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.validationError);
      expect(result.error?.code, OpenfinErrorCodes.invalidComponentSlotId);
      expect(
        result.error?.localizationKey,
        OpenfinErrorLocalizationKeys.invalidComponentSlotId,
      );
    });

    // Context: selectComponentVariant is called with a whitespace-only variantId.
    // Expected result: Returns validationError with OpenfinErrorCodes.invalidComponentVariantId.
    test(
      'selectComponentVariant_blankVariantId_returnsValidationError',
      () async {
        final PersistentComponentVariantPreferencesService service =
            PersistentComponentVariantPreferencesService(
              keyValueStore: InMemoryKeyValueStore(),
            );

        final ObjectResult<ComponentVariantPreferences> result = await service
            .selectComponentVariant(
              const SelectComponentVariantRequest(
                slotId: ComponentSlotIds.mediaCarousel,
                variantId: ' ',
              ),
            );

        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.validationError);
        expect(result.error?.code, OpenfinErrorCodes.invalidComponentVariantId);
        expect(
          result.error?.localizationKey,
          OpenfinErrorLocalizationKeys.invalidComponentVariantId,
        );
      },
    );

    // Context: Two slots have persisted overrides and resetComponentVariant targets only media.carousel.
    // Expected result: Removes media.carousel while preserving the sibling slot override in storage.
    test('resetComponentVariant_existingSlot_removesOnlyTargetSlot', () async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final PersistentComponentVariantPreferencesService service =
          PersistentComponentVariantPreferencesService(keyValueStore: store);

      await service.selectComponentVariant(
        const SelectComponentVariantRequest(
          slotId: ComponentSlotIds.mediaCarousel,
          variantId: ComponentVariantIds.carouselSpotlightBackdrop,
        ),
      );
      await service.selectComponentVariant(
        const SelectComponentVariantRequest(
          slotId: ComponentSlotIds.mediaDetail,
          variantId: 'detail.cinematic_glass',
        ),
      );

      final ObjectResult<ComponentVariantPreferences> resetResult =
          await service.resetComponentVariant(
            const ResetComponentVariantRequest(
              slotId: ComponentSlotIds.mediaCarousel,
            ),
          );

      expect(resetResult.isSuccess, isTrue);
      expect(resetResult.actionType, ResultActionType.delete);
      expect(
        resetResult.data?.selectedVariantIdForSlot(
          ComponentSlotIds.mediaCarousel,
        ),
        isNull,
      );
      expect(
        resetResult.data?.selectedVariantIdForSlot(
          ComponentSlotIds.mediaDetail,
        ),
        'detail.cinematic_glass',
      );
    });

    // Context: Multiple component variant overrides exist and resetAllComponentVariants is invoked.
    // Expected result: Clears storage completely and returns ComponentVariantPreferences.empty.
    test(
      'resetAllComponentVariants_populatedStore_clearsAllSelections',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentComponentVariantPreferencesService service =
            PersistentComponentVariantPreferencesService(keyValueStore: store);

        await service.selectComponentVariant(
          const SelectComponentVariantRequest(
            slotId: ComponentSlotIds.mediaCarousel,
            variantId: ComponentVariantIds.carouselSpotlightBackdrop,
          ),
        );

        final ObjectResult<ComponentVariantPreferences> resetAllResult =
            await service.resetAllComponentVariants(
              const ResetAllComponentVariantsRequest(),
            );

        expect(resetAllResult.isSuccess, isTrue);
        expect(resetAllResult.actionType, ResultActionType.delete);
        expect(resetAllResult.data, ComponentVariantPreferences.empty);
        expect(
          await store.readString(OpenfinStorageKeys.componentVariants),
          isNull,
        );
      },
    );

    // Context: The stored component variants payload contains malformed JSON.
    // Expected result: Recovers cleanly with ResultStatus.partialSuccess, empty defaults, and preferencesStorageCorrupted.
    test(
      'getComponentVariantPreferences_corruptedPayload_returnsPartialSuccessWithDefaults',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore(
          initialEntries: const <String, String>{
            OpenfinStorageKeys.componentVariants: '{corrupted-json',
          },
        );
        final PersistentComponentVariantPreferencesService service =
            PersistentComponentVariantPreferencesService(keyValueStore: store);

        final ObjectResult<ComponentVariantPreferences> result = await service
            .getComponentVariantPreferences(
              const GetComponentVariantPreferencesRequest(),
            );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.partialSuccess);
        expect(result.data, ComponentVariantPreferences.empty);
        expect(
          result.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
        expect(
          result.error?.localizationKey,
          OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
        );
      },
    );

    // Context: The underlying LocalKeyValueStore throws during writeString.
    // Expected result: Returns failure with OpenfinErrorCodes.preferencesStorageWriteFailed.
    test('selectComponentVariant_storageWriteFailure_returnsFailure', () async {
      final PersistentComponentVariantPreferencesService service =
          PersistentComponentVariantPreferencesService(
            keyValueStore: ThrowingKeyValueStore(throwOnWrite: true),
          );

      final ObjectResult<ComponentVariantPreferences> result = await service
          .selectComponentVariant(
            const SelectComponentVariantRequest(
              slotId: ComponentSlotIds.mediaCarousel,
              variantId: ComponentVariantIds.carouselSpotlightBackdrop,
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.failure);
      expect(
        result.error?.code,
        OpenfinErrorCodes.preferencesStorageWriteFailed,
      );
      expect(result.error?.cause, isA<StateError>());
    });
  });
}

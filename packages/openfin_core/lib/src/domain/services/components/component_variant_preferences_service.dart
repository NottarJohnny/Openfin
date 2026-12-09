import '../../models/components/component_variant_preferences.dart';
import '../../requests/components/get_component_variant_preferences_request.dart';
import '../../requests/components/reset_all_component_variants_request.dart';
import '../../requests/components/reset_component_variant_request.dart';
import '../../requests/components/select_component_variant_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart service contract for persisting and retrieving user-selected UI
/// component variant overrides ([ComponentVariantPreferences]).
///
/// All operations accept typed `BaseRequest` objects and return structured
/// [ObjectResult] envelopes instead of throwing raw exceptions across package
/// boundaries.
abstract interface class ComponentVariantPreferencesService {
  /// Reads the persisted [ComponentVariantPreferences].
  ///
  /// Returns `ResultStatus.partialSuccess` with
  /// [ComponentVariantPreferences.empty] and a structured
  /// `OpenfinErrorCodes.preferencesStorageCorrupted` error when the persisted
  /// payload is corrupted or unreadable.
  Future<ObjectResult<ComponentVariantPreferences>>
  getComponentVariantPreferences(GetComponentVariantPreferencesRequest request);

  /// Persists the selected variant for `request.slotId` and returns the
  /// updated immutable [ComponentVariantPreferences].
  ///
  /// Returns `ResultStatus.validationError` when `slotId` or `variantId` is
  /// blank, or `ResultStatus.failure` with
  /// `OpenfinErrorCodes.preferencesStorageWriteFailed` if persistence fails.
  Future<ObjectResult<ComponentVariantPreferences>> selectComponentVariant(
    SelectComponentVariantRequest request,
  );

  /// Removes any persisted variant override for `request.slotId`, restoring its
  /// default variant, and returns the updated [ComponentVariantPreferences].
  ///
  /// Returns `ResultStatus.validationError` when `slotId` is blank.
  Future<ObjectResult<ComponentVariantPreferences>> resetComponentVariant(
    ResetComponentVariantRequest request,
  );

  /// Clears all persisted component variant overrides and returns
  /// [ComponentVariantPreferences.empty].
  Future<ObjectResult<ComponentVariantPreferences>> resetAllComponentVariants(
    ResetAllComponentVariantsRequest request,
  );
}

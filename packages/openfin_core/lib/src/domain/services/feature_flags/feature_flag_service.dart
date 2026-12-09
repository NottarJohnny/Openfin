import '../../models/feature_flags/feature_flag_state.dart';
import '../../requests/feature_flags/get_feature_flags_request.dart';
import '../../requests/feature_flags/reset_feature_flags_request.dart';
import '../../requests/feature_flags/set_feature_flag_request.dart';
import '../../results/collection_result.dart';

/// Pure-Dart domain service contract managing Openfin's runtime feature flags.
///
/// Implementations enforce:
/// - Core-required protection (`isCoreRequired: true` cannot be disabled),
/// - Unknown flag rejection (`ResultStatus.notFound`),
/// - Parent-child dependency cascading (`dependsOnFlags`),
/// - Graceful corruption recovery (`ResultStatus.partialSuccess`).
abstract interface class FeatureFlagService {
  /// Returns the resolved [FeatureFlagState] for every registered feature flag.
  ///
  /// Returns `ResultStatus.partialSuccess` with a structured `OpenfinError` if
  /// persisted storage was corrupted and defaults were safely restored.
  Future<CollectionResult<FeatureFlagState>> getFeatureFlags(
    GetFeatureFlagsRequest request,
  );

  /// Updates a single registered feature flag described by [request] and
  /// returns the updated full list of resolved [FeatureFlagState]s.
  ///
  /// Returns `ResultStatus.notFound` if `request.flagId` is unknown, or
  /// `ResultStatus.validationError` when attempting to disable a core-required
  /// module flag.
  Future<CollectionResult<FeatureFlagState>> setFeatureFlag(
    SetFeatureFlagRequest request,
  );

  /// Restores all non-core feature flags back to their `defaultEnabled` values
  /// and returns the updated list of resolved [FeatureFlagState]s.
  Future<CollectionResult<FeatureFlagState>> resetFeatureFlags(
    ResetFeatureFlagsRequest request,
  );
}

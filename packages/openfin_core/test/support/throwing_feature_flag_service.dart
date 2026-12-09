import 'package:openfin_core/openfin_core.dart';

/// [FeatureFlagService] test double whose every operation throws a
/// [StateError], used to exercise the unexpected-exception safety net of
/// startup hydration.
final class ThrowingFeatureFlagService implements FeatureFlagService {
  /// Creates a [ThrowingFeatureFlagService].
  const ThrowingFeatureFlagService();

  @override
  Future<CollectionResult<FeatureFlagState>> getFeatureFlags(
    GetFeatureFlagsRequest request,
  ) {
    throw StateError('Simulated unexpected feature flag service crash.');
  }

  @override
  Future<CollectionResult<FeatureFlagState>> setFeatureFlag(
    SetFeatureFlagRequest request,
  ) {
    throw StateError('Simulated unexpected feature flag service crash.');
  }

  @override
  Future<CollectionResult<FeatureFlagState>> resetFeatureFlags(
    ResetFeatureFlagsRequest request,
  ) {
    throw StateError('Simulated unexpected feature flag service crash.');
  }
}

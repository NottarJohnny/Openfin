import '../../models/bootstrap/startup_preferences_snapshot.dart';
import '../../requests/bootstrap/hydrate_startup_preferences_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain service contract orchestrating pre-first-frame hydration of
/// non-sensitive appearance preferences, language preference, and runtime
/// feature flags.
abstract interface class StartupPreferencesHydrationService {
  /// Hydrates theme preferences, language preference, and feature flags into a
  /// unified [StartupPreferencesSnapshot] before Frame 1 mounts.
  ///
  /// Returns `ResultStatus.success` when all preference groups hydrate cleanly,
  /// or `ResultStatus.partialSuccess` with the primary recovery `OpenfinError`
  /// whenever one or more corrupted preference groups were safely restored to
  /// defaults.
  Future<ObjectResult<StartupPreferencesSnapshot>> hydrateStartupPreferences(
    HydrateStartupPreferencesRequest request,
  );
}

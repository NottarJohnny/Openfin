import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable Riverpod presentation state exposing all resolved
/// [FeatureFlagState] entries, a fast lookup map of effective runtime flag
/// booleans, and any non-blocking [lastError].
@immutable
final class FeatureFlagsViewState {
  /// Creates a [FeatureFlagsViewState].
  FeatureFlagsViewState({
    required Iterable<FeatureFlagState> flags,
    this.lastError,
    this.isUpdating = false,
  }) : flags = List<FeatureFlagState>.unmodifiable(flags),
       effectiveFlagsMap = Map<String, bool>.unmodifiable(<String, bool>{
         for (final FeatureFlagState flagState in flags)
           flagState.definition.id: flagState.effectiveEnabled,
       });

  /// Unmodifiable ordered list of all resolved feature flag states.
  final List<FeatureFlagState> flags;

  /// Unmodifiable map from flag ID to effective runtime enabled state.
  final Map<String, bool> effectiveFlagsMap;

  /// Optional structured error surfaced on validation rejection or storage
  /// recovery/failure.
  final OpenfinError? lastError;

  /// Whether a feature flag mutation is currently in progress.
  final bool isUpdating;

  /// Unmodifiable list of feature flags supported on the active host
  /// [OpenfinAppPlatform] and therefore visible in Settings UI.
  List<FeatureFlagState> get visibleFlags =>
      List<FeatureFlagState>.unmodifiable(
        flags.where(
          (FeatureFlagState flagState) => flagState.isSupportedOnActivePlatform,
        ),
      );

  /// Returns `true` when [flagId] is effectively enabled at runtime.
  bool isEffectiveEnabled(String flagId) {
    return effectiveFlagsMap[flagId] ?? false;
  }

  /// Returns `true` when all flags supported on the active platform match their
  /// platform-resolved default (`defaultEnabledOnActivePlatform`).
  ///
  /// Out-of-platform flags are intentionally excluded so forced-false
  /// unsupported flags never make "Reset to Defaults" appear dirty.
  bool get areAllDefaults {
    for (final FeatureFlagState flagState in visibleFlags) {
      if (!flagState.definition.isCoreRequired &&
          flagState.storedEnabled != flagState.defaultEnabledOnActivePlatform) {
        return false;
      }
    }
    return true;
  }

  /// Returns a copy of this view state with updated fields.
  FeatureFlagsViewState copyWith({
    Iterable<FeatureFlagState>? flags,
    OpenfinError? lastError,
    bool clearError = false,
    bool? isUpdating,
  }) {
    return FeatureFlagsViewState(
      flags: flags ?? this.flags,
      lastError: clearError ? null : (lastError ?? this.lastError),
      isUpdating: isUpdating ?? this.isUpdating,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! FeatureFlagsViewState ||
        other.lastError != lastError ||
        other.isUpdating != isUpdating ||
        other.flags.length != flags.length) {
      return false;
    }
    for (int index = 0; index < flags.length; index++) {
      if (other.flags[index] != flags[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(Object.hashAll(flags), lastError, isUpdating);
}

import 'package:meta/meta.dart';

/// Immutable bridge state carrying live runtime values of the three player
/// feature flags without coupling `feature_player` to `feature_settings`.
@immutable
final class PlayerFeatureFlagsState {
  /// Creates a [PlayerFeatureFlagsState].
  const PlayerFeatureFlagsState({
    this.isPlayerEnabled = true,
    this.isSkipSegmentsEnabled = true,
    this.isAutoplayNextEnabled = true,
  });

  /// Default all-enabled player feature flags state.
  static const PlayerFeatureFlagsState defaults = PlayerFeatureFlagsState();

  /// Effective runtime state of `capability.player.enabled`.
  final bool isPlayerEnabled;

  /// Effective runtime state of `player.feature.skip_segments`.
  final bool isSkipSegmentsEnabled;

  /// Effective runtime state of `player.feature.autoplay_next_episode`.
  final bool isAutoplayNextEnabled;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerFeatureFlagsState &&
        other.isPlayerEnabled == isPlayerEnabled &&
        other.isSkipSegmentsEnabled == isSkipSegmentsEnabled &&
        other.isAutoplayNextEnabled == isAutoplayNextEnabled;
  }

  @override
  int get hashCode => Object.hash(
    isPlayerEnabled,
    isSkipSegmentsEnabled,
    isAutoplayNextEnabled,
  );

  @override
  String toString() {
    return 'PlayerFeatureFlagsState('
        'isPlayerEnabled: $isPlayerEnabled, '
        'isSkipSegmentsEnabled: $isSkipSegmentsEnabled, '
        'isAutoplayNextEnabled: $isAutoplayNextEnabled'
        ')';
  }
}

import 'package:meta/meta.dart';

/// Immutable bridge state carrying live runtime values of the player feature
/// flags without coupling `feature_player` to `feature_settings`.
@immutable
final class PlayerFeatureFlagsState {
  /// Creates a [PlayerFeatureFlagsState].
  const PlayerFeatureFlagsState({
    this.isPlayerEnabled = true,
    this.isSkipSegmentsEnabled = true,
    this.isAutoplayNextEnabled = true,
    this.isCastEnabled = true,
    this.isCastVpnRelayEnabled = true,
    this.isVpnTransportActive = false,
  });

  /// Default all-enabled player feature flags state.
  static const PlayerFeatureFlagsState defaults = PlayerFeatureFlagsState();

  /// Effective runtime state of `capability.player.enabled`.
  final bool isPlayerEnabled;

  /// Effective runtime state of `player.feature.skip_segments`.
  final bool isSkipSegmentsEnabled;

  /// Effective runtime state of `player.feature.autoplay_next_episode`.
  final bool isAutoplayNextEnabled;

  /// Effective runtime state of `player.feature.cast`.
  final bool isCastEnabled;

  /// Effective runtime state of `player.feature.cast_vpn_relay`
  /// (`dependsOnFlags: [playerFeatureCast, capabilityVpnWireguardEnabled]`).
  final bool isCastVpnRelayEnabled;

  /// Whether Openfin's runtime network transport is currently routed over
  /// `VPN (WireGuard)` (`ADR-0013`), routing external LAN video casting through
  /// the session-scoped embedded LAN Cast relay (`ADR-0015`) when
  /// [isCastVpnRelayEnabled] is `true`.
  final bool isVpnTransportActive;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerFeatureFlagsState &&
        other.isPlayerEnabled == isPlayerEnabled &&
        other.isSkipSegmentsEnabled == isSkipSegmentsEnabled &&
        other.isAutoplayNextEnabled == isAutoplayNextEnabled &&
        other.isCastEnabled == isCastEnabled &&
        other.isCastVpnRelayEnabled == isCastVpnRelayEnabled &&
        other.isVpnTransportActive == isVpnTransportActive;
  }

  @override
  int get hashCode => Object.hash(
    isPlayerEnabled,
    isSkipSegmentsEnabled,
    isAutoplayNextEnabled,
    isCastEnabled,
    isCastVpnRelayEnabled,
    isVpnTransportActive,
  );

  @override
  String toString() {
    return 'PlayerFeatureFlagsState('
        'isPlayerEnabled: $isPlayerEnabled, '
        'isSkipSegmentsEnabled: $isSkipSegmentsEnabled, '
        'isAutoplayNextEnabled: $isAutoplayNextEnabled, '
        'isCastEnabled: $isCastEnabled, '
        'isCastVpnRelayEnabled: $isCastVpnRelayEnabled, '
        'isVpnTransportActive: $isVpnTransportActive'
        ')';
  }
}

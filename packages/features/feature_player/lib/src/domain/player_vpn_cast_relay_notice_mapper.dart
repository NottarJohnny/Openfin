import 'package:openfin_core/openfin_core.dart';

import 'player_transient_notice_kind.dart';

/// Maps structured VPN LAN Cast relay [OpenfinError] codes to localized
/// [PlayerTransientNoticeKind] categories surfaced in the fullscreen HUD.
abstract final class PlayerVpnCastRelayNoticeMapper {
  /// Returns `true` when [errorCode] represents a VPN LAN Cast relay lifecycle,
  /// capability, or local-network error rather than a generic receiver failure.
  static bool isVpnCastRelayErrorCode(String? errorCode) {
    return switch (errorCode) {
      OpenfinErrorCodes.playerCastVpnRelayNoLocalNetwork ||
      OpenfinErrorCodes.playerCastVpnRelayUnavailable ||
      OpenfinErrorCodes.playerCastVpnRelayStartFailed ||
      OpenfinErrorCodes.playerCastVpnRelayForegroundServiceFailed ||
      OpenfinErrorCodes.wireguardNotConnected => true,
      _ => false,
    };
  }

  /// Resolves the localized [PlayerTransientNoticeKind] corresponding to
  /// [error].
  static PlayerTransientNoticeKind mapError(OpenfinError? error) {
    return switch (error?.code) {
      OpenfinErrorCodes.playerCastVpnRelayNoLocalNetwork =>
        PlayerTransientNoticeKind.castVpnRelayNoLocalNetwork,
      OpenfinErrorCodes.playerCastVpnRelayUnavailable =>
        PlayerTransientNoticeKind.castVpnRelayUnavailable,
      OpenfinErrorCodes.playerCastVpnRelayStartFailed ||
      OpenfinErrorCodes.playerCastVpnRelayForegroundServiceFailed ||
      OpenfinErrorCodes.wireguardNotConnected =>
        PlayerTransientNoticeKind.castVpnRelayStartFailed,
      _ => PlayerTransientNoticeKind.castMediaLoadFailed,
    };
  }
}

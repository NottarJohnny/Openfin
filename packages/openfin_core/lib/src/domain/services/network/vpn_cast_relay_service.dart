import '../../models/network/vpn_cast_relay_session.dart';
import '../../requests/network/check_vpn_cast_relay_support_request.dart';
import '../../requests/network/start_vpn_cast_relay_request.dart';
import '../../requests/network/stop_vpn_cast_relay_request.dart';
import '../../requests/network/update_vpn_cast_relay_allowlist_request.dart';
import '../../results/action_result.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain service contract managing the ephemeral, session-scoped
/// LAN Cast HTTP relay hosted inside `openfin_wg_netstack` (`ADR-0015`).
///
/// Feature packages (such as `feature_player`) depend strictly on this
/// abstraction rather than importing `openfin_tunnel_wireguard` directly.
abstract interface class VpnCastRelayService {
  /// Returns the currently active LAN Cast relay session, or `null` when idle.
  VpnCastRelaySession? get currentSession;

  /// Broadcast stream emitting the active [VpnCastRelaySession] on startup or
  /// allowlist updates, and `null` whenever the relay stops or drops due to a
  /// WireGuard tunnel disconnect or LAN IPv4 address change.
  Stream<VpnCastRelaySession?> get sessionStream;

  /// Returns `true` strictly when a LAN Cast relay session is currently active
  /// and [candidateUrl] matches its exact RFC 1918 host, ephemeral port, and
  /// 256-bit `/c/<64-hex-token>/` prefix with zero path traversal.
  ///
  /// Wired into `MethodChannelPlayerCastService` to enforce the narrow,
  /// governed `ADR-0005` / `ADR-0015` cleartext Cast URL exception.
  bool isAuthorizedActiveRelayUrl(String candidateUrl);

  /// Queries whether the current host runtime and loaded native
  /// `openfin_wg_netstack` binary support embedded LAN Cast relaying.
  Future<ObjectResult<bool>> isRelaySupported(
    CheckVpnCastRelaySupportRequest request,
  );

  /// Binds and starts a session-scoped LAN Cast relay on the host's active
  /// RFC 1918 Wi-Fi/LAN IPv4 address with a fresh 256-bit CSPRNG token and the
  /// requested active-media allowlist.
  Future<ObjectResult<VpnCastRelaySession>> startRelay(
    StartVpnCastRelayRequest request,
  );

  /// Atomically replaces the active-media allowlist on the running relay
  /// session so prior items' paths immediately return `403 Forbidden`.
  Future<ObjectResult<VpnCastRelaySession>> updateAllowlist(
    UpdateVpnCastRelayAllowlistRequest request,
  );

  /// Tears down the active LAN Cast relay listener, revokes its 256-bit
  /// session token, clears the allowlist, and emits `null` on [sessionStream].
  Future<ActionResult> stopRelay(StopVpnCastRelayRequest request);
}

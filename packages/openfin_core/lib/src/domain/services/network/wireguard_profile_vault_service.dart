import '../../models/network/wireguard_tunnel_profile.dart';
import '../../requests/network/clear_wireguard_profile_request.dart';
import '../../requests/network/get_wireguard_profile_request.dart';
import '../../requests/network/save_wireguard_profile_request.dart';
import '../../results/action_result.dart';
import '../../results/object_result.dart';

/// Pure-Dart service contract managing encrypted storage of
/// [WireguardTunnelProfile] secrets (`PrivateKey`, optional `PresharedKey`,
/// `[Interface]`, and `[Peer]`) inside `SecureKeyValueStore`.
abstract interface class WireguardProfileVaultService {
  /// Reads and schema-validates the encrypted [WireguardTunnelProfile],
  /// returning `ObjectResult.success(data: null)` when unconfigured.
  Future<ObjectResult<WireguardTunnelProfile?>> getProfile(
    GetWireguardProfileRequest request,
  );

  /// Pre-validates and encrypts [SaveWireguardProfileRequest.profile] inside
  /// `SecureKeyValueStore`.
  Future<ObjectResult<WireguardTunnelProfile>> saveProfile(
    SaveWireguardProfileRequest request,
  );

  /// Permanently deletes the stored WireGuard profile without touching Jellyfin
  /// or Seerr session credentials.
  Future<ActionResult> clearProfile(ClearWireguardProfileRequest request);
}

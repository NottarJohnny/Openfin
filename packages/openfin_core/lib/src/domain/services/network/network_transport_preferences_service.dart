import '../../models/network/network_transport_mode.dart';
import '../../requests/network/get_network_transport_mode_request.dart';
import '../../requests/network/set_network_transport_mode_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart service contract managing persistence of the user's selected
/// [NetworkTransportMode] (`web` or `vpn`).
abstract interface class NetworkTransportPreferencesService {
  /// Reads the persisted [NetworkTransportMode], failing closed to
  /// [NetworkTransportMode.vpn] if local preference storage is corrupted while
  /// an encrypted WireGuard profile exists in `SecureKeyValueStore`.
  Future<ObjectResult<NetworkTransportMode>> getTransportMode(
    GetNetworkTransportModeRequest request,
  );

  /// Persists the selected [SetNetworkTransportModeRequest.mode].
  Future<ObjectResult<NetworkTransportMode>> setTransportMode(
    SetNetworkTransportModeRequest request,
  );
}

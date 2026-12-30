import '../../requests/network/parse_wireguard_config_request.dart';
import '../../results/object_result.dart';
import '../network/wireguard_tunnel_profile.dart';

/// Pure-Dart callback signature allowing `CompanionSubmissionValidator` and
/// `CompanionOnboardingServerService` to validate WireGuard `.conf` payloads
/// inline during HTTP `POST /pair/<TOKEN>/submit` without coupling
/// `openfin_core` or `feature_settings` to concrete `openfin_tunnel_wireguard`
/// implementations.
typedef WireguardConfigValidatorCallback =
    Future<ObjectResult<WireguardTunnelProfile>> Function(
      ParseWireguardConfigRequest request,
    );

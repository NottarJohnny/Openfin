import 'package:meta/meta.dart';

import '../../models/network/wireguard_tunnel_profile.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to pre-validate and persist an encrypted
/// [WireguardTunnelProfile] inside `WireguardProfileVaultService`.
@immutable
final class SaveWireguardProfileRequest extends BaseRequest {
  /// Creates a [SaveWireguardProfileRequest] wrapping candidate [profile].
  const SaveWireguardProfileRequest({
    required this.profile,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Candidate WireGuard tunnel profile to validate and store encrypted.
  final WireguardTunnelProfile profile;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SaveWireguardProfileRequest &&
        other.profile == profile &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(profile, correlationId, serverId);

  @override
  String toString() {
    return 'SaveWireguardProfileRequest('
        'profile: $profile, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

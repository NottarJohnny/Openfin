import 'package:meta/meta.dart';

import '../../models/network/vpn_cast_relay_allowlist.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Typed request to atomically replace the active-media allowlist on a running
/// LAN Cast relay session (for example when switching episodes, quality
/// versions, or transcoded audio tracks mid-cast).
@immutable
final class UpdateVpnCastRelayAllowlistRequest extends BaseRequest {
  /// Creates an [UpdateVpnCastRelayAllowlistRequest].
  const UpdateVpnCastRelayAllowlistRequest({
    required this.allowlist,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Replacement active-media-only path allowlist that immediately invalidates
  /// any previous media item's paths.
  final VpnCastRelayAllowlist allowlist;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UpdateVpnCastRelayAllowlistRequest &&
        other.allowlist == allowlist &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(allowlist, correlationId, serverId);

  @override
  String toString() {
    return 'UpdateVpnCastRelayAllowlistRequest('
        'allowlist: $allowlist, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

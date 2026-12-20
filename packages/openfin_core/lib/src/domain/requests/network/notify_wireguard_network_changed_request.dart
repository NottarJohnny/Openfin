import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract notifying the active userspace WireGuard tunnel of an OS
/// network interface change or foreground resume so it can non-destructively
/// rebind UDP sockets (`BindUpdate`), flush idle upstream HTTP connections, and
/// verify peer liveness within [probeTimeout].
@immutable
final class NotifyWireguardNetworkChangedRequest extends BaseRequest {
  /// Creates a [NotifyWireguardNetworkChangedRequest].
  const NotifyWireguardNetworkChangedRequest({
    this.probeTimeout = defaultProbeTimeout,
    this.reason,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Default bounded timeout awaiting a fresh WireGuard handshake or confirmed
  /// peer liveness after UDP socket rebinding (`2500 ms`).
  static const Duration defaultProbeTimeout = Duration(milliseconds: 2500);

  /// Bounded duration allowed for the post-rebind handshake liveness probe.
  final Duration probeTimeout;

  /// Optional non-secret diagnostic trigger label (for example `'app_resumed'`
  /// or `'network_roaming'`).
  final String? reason;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is NotifyWireguardNetworkChangedRequest &&
        other.probeTimeout == probeTimeout &&
        other.reason == reason &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode =>
      Object.hash(probeTimeout, reason, correlationId, serverId);

  @override
  String toString() {
    return 'NotifyWireguardNetworkChangedRequest('
        'probeTimeout: $probeTimeout, '
        'reason: $reason, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

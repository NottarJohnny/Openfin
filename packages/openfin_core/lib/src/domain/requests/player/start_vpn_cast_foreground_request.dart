import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Typed request to promote the Android VPN Cast Foreground Service
/// (`mediaPlayback`), display the localized ongoing notification, and acquire
/// `WifiLock` + partial `WakeLock` strictly while relaying over WireGuard VPN.
@immutable
final class StartVpnCastForegroundRequest extends BaseRequest {
  /// Creates a [StartVpnCastForegroundRequest].
  const StartVpnCastForegroundRequest({
    required this.deviceName,
    this.mediaTitle,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Display name of the connected Cast receiver (shown in notification body).
  final String deviceName;

  /// Optional title of the currently relayed movie or episode.
  final String? mediaTitle;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is StartVpnCastForegroundRequest &&
        other.deviceName == deviceName &&
        other.mediaTitle == mediaTitle &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode =>
      Object.hash(deviceName, mediaTitle, correlationId, serverId);

  @override
  String toString() {
    return 'StartVpnCastForegroundRequest('
        'deviceName: $deviceName, '
        'mediaTitle: $mediaTitle, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

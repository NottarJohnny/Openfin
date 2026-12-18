import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to launch the platform camera QR scanner overlay and
/// return a decoded WireGuard `.conf` payload in memory.
@immutable
final class ScanWireguardQrCodeRequest extends BaseRequest {
  /// Creates a [ScanWireguardQrCodeRequest].
  const ScanWireguardQrCodeRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ScanWireguardQrCodeRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() =>
      'ScanWireguardQrCodeRequest(correlationId: $correlationId, serverId: $serverId)';
}

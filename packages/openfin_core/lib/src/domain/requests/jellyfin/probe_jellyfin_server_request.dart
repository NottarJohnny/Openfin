import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to probe public server metadata on a Jellyfin server
/// (`GET /System/Info/Public`).
@immutable
final class ProbeJellyfinServerRequest extends BaseRequest {
  /// Creates a [ProbeJellyfinServerRequest].
  const ProbeJellyfinServerRequest({
    required this.rawServerUrl,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// User-entered or canonical Jellyfin server base URL.
  final String rawServerUrl;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ProbeJellyfinServerRequest &&
        other.rawServerUrl == rawServerUrl &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(rawServerUrl, correlationId, serverId);

  @override
  String toString() {
    return 'ProbeJellyfinServerRequest('
        'rawServerUrl: $rawServerUrl, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to probe a candidate Seerr server's reachability,
/// version status, and public authentication capabilities before sign-in.
@immutable
final class ProbeSeerrServerRequest extends BaseRequest {
  /// Creates a [ProbeSeerrServerRequest] targeting [rawServerUrl].
  const ProbeSeerrServerRequest({
    required this.rawServerUrl,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// User-entered or canonical Seerr server base URL to normalize and probe.
  final String rawServerUrl;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ProbeSeerrServerRequest &&
        other.rawServerUrl == rawServerUrl &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(rawServerUrl, correlationId, serverId);

  @override
  String toString() {
    return 'ProbeSeerrServerRequest('
        'rawServerUrl: $rawServerUrl, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

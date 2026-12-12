import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used by `ExternalUrlLauncherService` to open an external
/// HTTPS URL in a host OS application or web browser.
@immutable
final class LaunchExternalUrlRequest extends BaseRequest {
  /// Creates a [LaunchExternalUrlRequest].
  const LaunchExternalUrlRequest({
    required this.url,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Target HTTPS URL to open externally.
  final String url;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LaunchExternalUrlRequest &&
        other.url == url &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(url, correlationId, serverId);

  @override
  String toString() {
    return 'LaunchExternalUrlRequest('
        'url: $url, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

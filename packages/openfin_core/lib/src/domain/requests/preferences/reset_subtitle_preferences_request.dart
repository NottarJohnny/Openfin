import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to reset text subtitle appearance preferences back to
/// their canonical defaults.
@immutable
final class ResetSubtitlePreferencesRequest extends BaseRequest {
  /// Creates a [ResetSubtitlePreferencesRequest].
  const ResetSubtitlePreferencesRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.update);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ResetSubtitlePreferencesRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'ResetSubtitlePreferencesRequest(correlationId: $correlationId)';
  }
}

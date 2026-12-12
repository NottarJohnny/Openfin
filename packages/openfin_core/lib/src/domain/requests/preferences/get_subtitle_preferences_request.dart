import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to load persisted text subtitle appearance
/// preferences.
@immutable
final class GetSubtitlePreferencesRequest extends BaseRequest {
  /// Creates a [GetSubtitlePreferencesRequest].
  const GetSubtitlePreferencesRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetSubtitlePreferencesRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'GetSubtitlePreferencesRequest(correlationId: $correlationId)';
  }
}

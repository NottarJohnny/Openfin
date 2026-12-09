import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to pre-hydrate theme preferences, language preference,
/// and runtime feature flags into a single `StartupPreferencesSnapshot` prior
/// to mounting Frame 1.
@immutable
final class HydrateStartupPreferencesRequest extends BaseRequest {
  /// Creates a [HydrateStartupPreferencesRequest].
  const HydrateStartupPreferencesRequest({super.correlationId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is HydrateStartupPreferencesRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'HydrateStartupPreferencesRequest(correlationId: $correlationId)';
  }
}

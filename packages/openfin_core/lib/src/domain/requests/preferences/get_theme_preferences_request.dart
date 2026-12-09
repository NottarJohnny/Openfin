import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to read the active [OpenfinThemePreferences] from
/// `ThemePreferencesService`.
@immutable
final class GetThemePreferencesRequest extends BaseRequest {
  /// Creates a [GetThemePreferencesRequest].
  const GetThemePreferencesRequest({super.correlationId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetThemePreferencesRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'GetThemePreferencesRequest(correlationId: $correlationId)';
  }
}

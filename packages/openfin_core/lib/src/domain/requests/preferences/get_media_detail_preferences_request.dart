import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to read the active [MediaDetailDisplayPreferences].
@immutable
final class GetMediaDetailPreferencesRequest extends BaseRequest {
  /// Creates a [GetMediaDetailPreferencesRequest].
  const GetMediaDetailPreferencesRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetMediaDetailPreferencesRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'GetMediaDetailPreferencesRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request object for retrieving all resolved feature flag states from
/// `FeatureFlagService`.
@immutable
final class GetFeatureFlagsRequest extends BaseRequest {
  /// Creates a [GetFeatureFlagsRequest].
  const GetFeatureFlagsRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);
}

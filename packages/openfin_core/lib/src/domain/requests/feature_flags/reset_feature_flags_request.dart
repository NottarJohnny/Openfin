import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request object for restoring all registered feature flags back to their
/// `FeatureFlagDefinition.defaultEnabled` values.
@immutable
final class ResetFeatureFlagsRequest extends BaseRequest {
  /// Creates a [ResetFeatureFlagsRequest].
  const ResetFeatureFlagsRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.update);
}

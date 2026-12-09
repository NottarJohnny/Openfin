import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request object for toggling a single registered feature flag via
/// `FeatureFlagService`.
@immutable
final class SetFeatureFlagRequest extends BaseRequest {
  /// Creates a [SetFeatureFlagRequest].
  const SetFeatureFlagRequest({
    required this.flagId,
    required this.isEnabled,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Identifier of the registered feature flag to update.
  final String flagId;

  /// Desired enabled (`true`) or disabled (`false`) preference for [flagId].
  final bool isEnabled;
}

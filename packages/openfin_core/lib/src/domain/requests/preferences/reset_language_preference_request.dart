import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request object for resetting the active `OpenfinLanguagePreference` back to
/// `OpenfinLanguagePreference.system`.
@immutable
final class ResetLanguagePreferenceRequest extends BaseRequest {
  /// Creates a [ResetLanguagePreferenceRequest].
  const ResetLanguagePreferenceRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.update);
}

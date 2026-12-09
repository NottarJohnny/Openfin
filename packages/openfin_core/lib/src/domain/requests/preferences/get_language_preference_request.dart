import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request object for reading the persisted `OpenfinLanguagePreference` from
/// `LanguagePreferenceService`.
@immutable
final class GetLanguagePreferenceRequest extends BaseRequest {
  /// Creates a [GetLanguagePreferenceRequest].
  const GetLanguagePreferenceRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);
}

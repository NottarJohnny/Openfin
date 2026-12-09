import 'package:meta/meta.dart';

import '../../models/preferences/openfin_language_preference.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request object for updating and persisting the active
/// [OpenfinLanguagePreference] via `LanguagePreferenceService`.
@immutable
final class UpdateLanguagePreferenceRequest extends BaseRequest {
  /// Creates an [UpdateLanguagePreferenceRequest].
  const UpdateLanguagePreferenceRequest({
    required this.languagePreference,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Target language preference (`system`, `english`, or `french`).
  final OpenfinLanguagePreference languagePreference;
}

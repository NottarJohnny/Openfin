import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/seerr/seerr_authentication_result.dart';
import '../../../domain/models/seerr/seerr_server_probe_result.dart';
import '../../../domain/models/seerr/seerr_session_validation_result.dart';
import '../../../domain/requests/seerr/authenticate_seerr_request.dart';
import '../../../domain/requests/seerr/logout_seerr_request.dart';
import '../../../domain/requests/seerr/probe_seerr_server_request.dart';
import '../../../domain/requests/seerr/validate_seerr_session_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/seerr/seerr_connection_service.dart';

/// Safe fallback implementation of [SeerrConnectionService] used when no
/// concrete HTTP connector has been overridden at the composition root.
///
/// Instead of throwing `UnimplementedError` or crashing widget trees in
/// isolated test harnesses, every operation returns a structured failure
/// carrying [OpenfinErrorCodes.seerrConnectorNotConfigured].
final class UnconfiguredSeerrConnectionService
    implements SeerrConnectionService {
  /// Creates an [UnconfiguredSeerrConnectionService].
  const UnconfiguredSeerrConnectionService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.seerrConnectorNotConfigured,
    localizationKey: OpenfinErrorLocalizationKeys.seerrConnectorNotConfigured,
    technicalMessage:
        'No SeerrConnectionService implementation is configured in the active '
        'composition root.',
  );

  @override
  Future<ObjectResult<SeerrServerProbeResult>> probeServer(
    ProbeSeerrServerRequest request,
  ) async {
    return ObjectResult<SeerrServerProbeResult>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<SeerrAuthenticationResult>> authenticate(
    AuthenticateSeerrRequest request,
  ) async {
    return ObjectResult<SeerrAuthenticationResult>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<SeerrSessionValidationResult>> validateSession(
    ValidateSeerrSessionRequest request,
  ) async {
    return ObjectResult<SeerrSessionValidationResult>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> logout(LogoutSeerrRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}

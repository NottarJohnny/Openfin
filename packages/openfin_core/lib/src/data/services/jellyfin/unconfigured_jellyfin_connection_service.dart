import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/jellyfin/jellyfin_authentication_result.dart';
import '../../../domain/models/jellyfin/jellyfin_public_system_info.dart';
import '../../../domain/models/jellyfin/jellyfin_quick_connect_initiation.dart';
import '../../../domain/models/jellyfin/jellyfin_quick_connect_poll_state.dart';
import '../../../domain/models/jellyfin/jellyfin_session_validation_result.dart';
import '../../../domain/requests/jellyfin/authenticate_jellyfin_quick_connect_request.dart';
import '../../../domain/requests/jellyfin/authenticate_jellyfin_request.dart';
import '../../../domain/requests/jellyfin/initiate_jellyfin_quick_connect_request.dart';
import '../../../domain/requests/jellyfin/logout_jellyfin_request.dart';
import '../../../domain/requests/jellyfin/poll_jellyfin_quick_connect_request.dart';
import '../../../domain/requests/jellyfin/probe_jellyfin_server_request.dart';
import '../../../domain/requests/jellyfin/validate_jellyfin_session_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/jellyfin/jellyfin_connection_service.dart';

/// Safe fallback implementation of [JellyfinConnectionService] used when no
/// concrete HTTP connector has been overridden at the composition root.
///
/// Instead of throwing `UnimplementedError` or crashing widget trees in
/// isolated test harnesses, every operation returns a structured failure
/// carrying [OpenfinErrorCodes.jellyfinConnectorNotConfigured].
final class UnconfiguredJellyfinConnectionService
    implements JellyfinConnectionService {
  /// Creates an [UnconfiguredJellyfinConnectionService].
  const UnconfiguredJellyfinConnectionService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.jellyfinConnectorNotConfigured,
    localizationKey:
        OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
    technicalMessage:
        'No JellyfinConnectionService implementation is configured in the '
        'active composition root.',
  );

  @override
  Future<ObjectResult<JellyfinPublicSystemInfo>> probeServer(
    ProbeJellyfinServerRequest request,
  ) async {
    return ObjectResult<JellyfinPublicSystemInfo>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinAuthenticationResult>> authenticate(
    AuthenticateJellyfinRequest request,
  ) async {
    return ObjectResult<JellyfinAuthenticationResult>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinQuickConnectInitiation>> initiateQuickConnect(
    InitiateJellyfinQuickConnectRequest request,
  ) async {
    return ObjectResult<JellyfinQuickConnectInitiation>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinQuickConnectPollState>> pollQuickConnect(
    PollJellyfinQuickConnectRequest request,
  ) async {
    return ObjectResult<JellyfinQuickConnectPollState>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinAuthenticationResult>>
  authenticateWithQuickConnect(
    AuthenticateJellyfinQuickConnectRequest request,
  ) async {
    return ObjectResult<JellyfinAuthenticationResult>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinSessionValidationResult>> validateSession(
    ValidateJellyfinSessionRequest request,
  ) async {
    return ObjectResult<JellyfinSessionValidationResult>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> logout(LogoutJellyfinRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}

import '../../models/seerr/seerr_authentication_result.dart';
import '../../models/seerr/seerr_server_probe_result.dart';
import '../../models/seerr/seerr_session_validation_result.dart';
import '../../requests/seerr/authenticate_seerr_request.dart';
import '../../requests/seerr/logout_seerr_request.dart';
import '../../requests/seerr/probe_seerr_server_request.dart';
import '../../requests/seerr/validate_seerr_session_request.dart';
import '../../results/action_result.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain service contract for connecting to, authenticating with,
/// validating sessions against, and signing out of a Seerr (or compatible
/// Jellyseerr / Overseerr v1 API) server.
///
/// Concrete HTTP implementations live exclusively in `openfin_connector_seerr`
/// and are injected at the composition root (`apps/*`) so `openfin_core` and
/// `feature_*` packages remain decoupled from transport libraries.
abstract interface class SeerrConnectionService {
  /// Validates and normalizes [request.rawServerUrl] and probes Seerr's public
  /// status and capability endpoints (`GET /api/v1/status` and
  /// `GET /api/v1/settings/public`).
  Future<ObjectResult<SeerrServerProbeResult>> probeServer(
    ProbeSeerrServerRequest request,
  );

  /// Probes server capabilities, authenticates the user via Jellyfin or local
  /// Seerr login, extracts the `connect.sid` session cookie, and returns
  /// passwordless credentials ready for vault storage.
  Future<ObjectResult<SeerrAuthenticationResult>> authenticate(
    AuthenticateSeerrRequest request,
  );

  /// Validates an existing persisted `connect.sid` session against
  /// `GET /api/v1/auth/me` and refreshes server metadata via
  /// `GET /api/v1/status`.
  Future<ObjectResult<SeerrSessionValidationResult>> validateSession(
    ValidateSeerrSessionRequest request,
  );

  /// Sends a best-effort `POST /api/v1/auth/logout` request to revoke the
  /// active Seerr server session.
  Future<ActionResult> logout(LogoutSeerrRequest request);
}

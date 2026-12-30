import '../../models/jellyfin/jellyfin_authentication_result.dart';
import '../../models/jellyfin/jellyfin_public_system_info.dart';
import '../../models/jellyfin/jellyfin_quick_connect_initiation.dart';
import '../../models/jellyfin/jellyfin_quick_connect_poll_state.dart';
import '../../models/jellyfin/jellyfin_session_validation_result.dart';
import '../../requests/jellyfin/authenticate_jellyfin_quick_connect_request.dart';
import '../../requests/jellyfin/authenticate_jellyfin_request.dart';
import '../../requests/jellyfin/initiate_jellyfin_quick_connect_request.dart';
import '../../requests/jellyfin/logout_jellyfin_request.dart';
import '../../requests/jellyfin/poll_jellyfin_quick_connect_request.dart';
import '../../requests/jellyfin/probe_jellyfin_server_request.dart';
import '../../requests/jellyfin/validate_jellyfin_session_request.dart';
import '../../results/action_result.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain contract for connecting to, authenticating with,
/// validating sessions against, and signing out of a Jellyfin media server
/// over mandatory HTTPS (`https://`) or verified WireGuard loopback bridge
/// wire URLs.
///
/// Concrete HTTP implementations live in `openfin_connector_jellyfin` and are
/// wired at the application composition root so feature packages remain
/// completely decoupled from network transport details.
abstract interface class JellyfinConnectionService {
  /// Probes `GET System/Info/Public` to verify server reachability, confirm a
  /// valid Jellyfin server response, and inspect initialization status.
  Future<ObjectResult<JellyfinPublicSystemInfo>> probeServer(
    ProbeJellyfinServerRequest request,
  );

  /// Probes public server initialization (`StartupWizardCompleted == true`)
  /// and authenticates via `POST Users/AuthenticateByName`, returning
  /// passwordless [JellyfinSessionCredentials] paired with server and user
  /// metadata.
  Future<ObjectResult<JellyfinAuthenticationResult>> authenticate(
    AuthenticateJellyfinRequest request,
  );

  /// Probes `GET System/Info/Public` (`StartupWizardCompleted == true`),
  /// confirms `GET QuickConnect/Enabled` is enabled on the server, and
  /// initiates a Quick Connect pairing session via
  /// `POST QuickConnect/Initiate`.
  ///
  /// Returns `ResultStatus.failure` carrying
  /// `OpenfinErrorCodes.jellyfinQuickConnectDisabled` when the server has
  /// Quick Connect disabled.
  Future<ObjectResult<JellyfinQuickConnectInitiation>> initiateQuickConnect(
    InitiateJellyfinQuickConnectRequest request,
  );

  /// Polls approval status for an active Quick Connect session via
  /// `GET QuickConnect/Connect?secret=<secret>`.
  ///
  /// Maps HTTP `404` to `ResultStatus.notFound` with
  /// `OpenfinErrorCodes.jellyfinQuickConnectExpired`, `401`/`403` to
  /// `OpenfinErrorCodes.jellyfinQuickConnectDisabled`, and network/timeout
  /// errors to `ResultStatus.offline`.
  Future<ObjectResult<JellyfinQuickConnectPollState>> pollQuickConnect(
    PollJellyfinQuickConnectRequest request,
  );

  /// Exchanges an approved Quick Connect secret for passwordless
  /// [JellyfinSessionCredentials] via `POST Users/AuthenticateWithQuickConnect`.
  Future<ObjectResult<JellyfinAuthenticationResult>>
  authenticateWithQuickConnect(AuthenticateJellyfinQuickConnectRequest request);

  /// Validates an existing persisted access token via `GET Users/Me`
  /// (failing fast on `401` / `403`) and refreshes public server metadata via
  /// `GET System/Info/Public`.
  Future<ObjectResult<JellyfinSessionValidationResult>> validateSession(
    ValidateJellyfinSessionRequest request,
  );

  /// Performs a best-effort remote session sign-out via
  /// `POST Sessions/Logout`.
  Future<ActionResult> logout(LogoutJellyfinRequest request);
}

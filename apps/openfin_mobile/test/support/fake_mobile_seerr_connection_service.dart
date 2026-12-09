import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory test double for [SeerrConnectionService] used by
/// `openfin_mobile` Catalogue widget tests.
final class FakeMobileSeerrConnectionService implements SeerrConnectionService {
  /// Creates a [FakeMobileSeerrConnectionService] with optional handlers.
  FakeMobileSeerrConnectionService({this.validateSessionHandler});

  /// Optional custom handler for [validateSession].
  Future<ObjectResult<SeerrSessionValidationResult>> Function(
    ValidateSeerrSessionRequest request,
  )?
  validateSessionHandler;

  /// Count of [validateSession] invocations.
  int validateSessionCallCount = 0;

  @override
  Future<ObjectResult<SeerrServerProbeResult>> probeServer(
    ProbeSeerrServerRequest request,
  ) async {
    return const ObjectResult<SeerrServerProbeResult>.success(
      actionType: ResultActionType.fetch,
      data: SeerrServerProbeResult(
        canonicalServerUrl: 'https://seerr.example.com',
        serverStatus: SeerrServerStatus(version: '2.5.0'),
        publicSettings: SeerrPublicSettings(
          isInitialized: true,
          isLocalLoginEnabled: true,
          mediaServerType: 2,
        ),
      ),
    );
  }

  @override
  Future<ObjectResult<SeerrAuthenticationResult>> authenticate(
    AuthenticateSeerrRequest request,
  ) async {
    return const ObjectResult<SeerrAuthenticationResult>.success(
      actionType: ResultActionType.authenticate,
      data: SeerrAuthenticationResult(
        credentials: SeerrSessionCredentials(
          serverUrl: 'https://seerr.example.com',
          authMode: SeerrAuthMode.jellyfin,
          userId: '42',
          username: 'alice',
          sessionCredential: 'connect.sid=s%3Amobile-cookie',
        ),
        serverStatus: SeerrServerStatus(version: '2.5.0'),
        userProfile: SeerrUserProfile(
          userId: '42',
          username: 'alice',
          permissions: 32,
        ),
      ),
    );
  }

  @override
  Future<ObjectResult<SeerrSessionValidationResult>> validateSession(
    ValidateSeerrSessionRequest request,
  ) async {
    validateSessionCallCount++;
    if (validateSessionHandler != null) {
      return validateSessionHandler!(request);
    }
    return const ObjectResult<SeerrSessionValidationResult>.success(
      actionType: ResultActionType.fetch,
      data: SeerrSessionValidationResult(
        serverStatus: SeerrServerStatus(version: '2.5.0'),
        userProfile: SeerrUserProfile(
          userId: '42',
          username: 'alice',
          permissions: 32,
        ),
      ),
    );
  }

  @override
  Future<ActionResult> logout(LogoutSeerrRequest request) async {
    return ActionResult.success(actionType: request.actionType);
  }
}

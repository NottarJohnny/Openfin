import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory test double for [SeerrConnectionService] used by
/// `feature_settings` notifier and widget tests.
final class FakeSeerrConnectionService implements SeerrConnectionService {
  /// Creates a [FakeSeerrConnectionService] with optional per-method handlers.
  FakeSeerrConnectionService({
    this.probeServerHandler,
    this.authenticateHandler,
    this.validateSessionHandler,
    this.logoutHandler,
  });

  /// Optional custom handler for [probeServer].
  Future<ObjectResult<SeerrServerProbeResult>> Function(
    ProbeSeerrServerRequest request,
  )?
  probeServerHandler;

  /// Optional custom handler for [authenticate].
  Future<ObjectResult<SeerrAuthenticationResult>> Function(
    AuthenticateSeerrRequest request,
  )?
  authenticateHandler;

  /// Optional custom handler for [validateSession].
  Future<ObjectResult<SeerrSessionValidationResult>> Function(
    ValidateSeerrSessionRequest request,
  )?
  validateSessionHandler;

  /// Optional custom handler for [logout].
  Future<ActionResult> Function(LogoutSeerrRequest request)? logoutHandler;

  /// Recorded [probeServer] calls.
  final List<ProbeSeerrServerRequest> probeServerCalls =
      <ProbeSeerrServerRequest>[];

  /// Recorded [authenticate] calls.
  final List<AuthenticateSeerrRequest> authenticateCalls =
      <AuthenticateSeerrRequest>[];

  /// Recorded [validateSession] calls.
  final List<ValidateSeerrSessionRequest> validateSessionCalls =
      <ValidateSeerrSessionRequest>[];

  /// Recorded [logout] calls.
  final List<LogoutSeerrRequest> logoutCalls = <LogoutSeerrRequest>[];

  @override
  Future<ObjectResult<SeerrServerProbeResult>> probeServer(
    ProbeSeerrServerRequest request,
  ) async {
    probeServerCalls.add(request);
    if (probeServerHandler != null) {
      return probeServerHandler!(request);
    }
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
    authenticateCalls.add(request);
    if (authenticateHandler != null) {
      return authenticateHandler!(request);
    }
    final String normalizedUrl =
        OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
          request.rawServerUrl,
        ) ??
        request.rawServerUrl;
    return ObjectResult<SeerrAuthenticationResult>.success(
      actionType: request.actionType,
      data: SeerrAuthenticationResult(
        credentials: SeerrSessionCredentials(
          serverUrl: normalizedUrl,
          authMode: request.authMode,
          userId: '42',
          username: request.accountIdentifier.trim(),
          sessionCredential: 'connect.sid=s%3Afake-session-token',
        ),
        serverStatus: const SeerrServerStatus(version: '2.5.0'),
        userProfile: SeerrUserProfile(
          userId: '42',
          username: request.accountIdentifier.trim(),
          permissions: 32,
        ),
      ),
    );
  }

  @override
  Future<ObjectResult<SeerrSessionValidationResult>> validateSession(
    ValidateSeerrSessionRequest request,
  ) async {
    validateSessionCalls.add(request);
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
    logoutCalls.add(request);
    if (logoutHandler != null) {
      return logoutHandler!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }
}

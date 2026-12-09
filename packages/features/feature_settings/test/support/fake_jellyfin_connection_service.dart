import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory test double for [JellyfinConnectionService] used by
/// `feature_settings` notifier and widget tests.
final class FakeJellyfinConnectionService implements JellyfinConnectionService {
  /// Creates a [FakeJellyfinConnectionService] with optional per-method
  /// handlers.
  FakeJellyfinConnectionService({
    this.probeServerHandler,
    this.authenticateHandler,
    this.validateSessionHandler,
    this.logoutHandler,
  });

  /// Optional custom handler for [probeServer].
  Future<ObjectResult<JellyfinPublicSystemInfo>> Function(
    ProbeJellyfinServerRequest request,
  )?
  probeServerHandler;

  /// Optional custom handler for [authenticate].
  Future<ObjectResult<JellyfinAuthenticationResult>> Function(
    AuthenticateJellyfinRequest request,
  )?
  authenticateHandler;

  /// Optional custom handler for [validateSession].
  Future<ObjectResult<JellyfinSessionValidationResult>> Function(
    ValidateJellyfinSessionRequest request,
  )?
  validateSessionHandler;

  /// Optional custom handler for [logout].
  Future<ActionResult> Function(LogoutJellyfinRequest request)? logoutHandler;

  /// Recorded [probeServer] calls.
  final List<ProbeJellyfinServerRequest> probeServerCalls =
      <ProbeJellyfinServerRequest>[];

  /// Recorded [authenticate] calls.
  final List<AuthenticateJellyfinRequest> authenticateCalls =
      <AuthenticateJellyfinRequest>[];

  /// Recorded [validateSession] calls.
  final List<ValidateJellyfinSessionRequest> validateSessionCalls =
      <ValidateJellyfinSessionRequest>[];

  /// Recorded [logout] calls.
  final List<LogoutJellyfinRequest> logoutCalls = <LogoutJellyfinRequest>[];

  @override
  Future<ObjectResult<JellyfinPublicSystemInfo>> probeServer(
    ProbeJellyfinServerRequest request,
  ) async {
    probeServerCalls.add(request);
    if (probeServerHandler != null) {
      return probeServerHandler!(request);
    }
    return const ObjectResult<JellyfinPublicSystemInfo>.success(
      actionType: ResultActionType.fetch,
      data: JellyfinPublicSystemInfo(
        serverId: 'jf-server-1',
        serverName: 'Home Jellyfin',
        version: '10.10.3',
        productName: 'Jellyfin Server',
        isStartupWizardCompleted: true,
      ),
    );
  }

  @override
  Future<ObjectResult<JellyfinAuthenticationResult>> authenticate(
    AuthenticateJellyfinRequest request,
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
    return ObjectResult<JellyfinAuthenticationResult>.success(
      actionType: request.actionType,
      data: JellyfinAuthenticationResult(
        credentials: JellyfinSessionCredentials(
          serverUrl: normalizedUrl,
          serverId: 'jf-server-1',
          userId: 'jf-user-1',
          deviceId: request.deviceId,
          username: request.username.trim(),
          accessToken: 'jf-fake-access-token',
        ),
        serverInfo: const JellyfinPublicSystemInfo(
          serverId: 'jf-server-1',
          serverName: 'Home Jellyfin',
          version: '10.10.3',
          productName: 'Jellyfin Server',
          isStartupWizardCompleted: true,
        ),
        userProfile: JellyfinUserProfile(
          userId: 'jf-user-1',
          username: request.username.trim(),
          isAdministrator: false,
          hasPassword: true,
        ),
      ),
    );
  }

  @override
  Future<ObjectResult<JellyfinSessionValidationResult>> validateSession(
    ValidateJellyfinSessionRequest request,
  ) async {
    validateSessionCalls.add(request);
    if (validateSessionHandler != null) {
      return validateSessionHandler!(request);
    }
    return const ObjectResult<JellyfinSessionValidationResult>.success(
      actionType: ResultActionType.fetch,
      data: JellyfinSessionValidationResult(
        serverInfo: JellyfinPublicSystemInfo(
          serverId: 'jf-server-1',
          serverName: 'Home Jellyfin',
          version: '10.10.3',
          productName: 'Jellyfin Server',
          isStartupWizardCompleted: true,
        ),
        userProfile: JellyfinUserProfile(
          userId: 'jf-user-1',
          username: 'alice',
          isAdministrator: false,
          hasPassword: true,
        ),
      ),
    );
  }

  @override
  Future<ActionResult> logout(LogoutJellyfinRequest request) async {
    logoutCalls.add(request);
    if (logoutHandler != null) {
      return logoutHandler!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }
}

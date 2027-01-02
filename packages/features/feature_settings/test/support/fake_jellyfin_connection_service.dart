import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory test double for [JellyfinConnectionService] used by
/// `feature_settings` notifier and widget tests.
final class FakeJellyfinConnectionService implements JellyfinConnectionService {
  /// Creates a [FakeJellyfinConnectionService] with optional per-method
  /// handlers.
  FakeJellyfinConnectionService({
    this.probeServerHandler,
    this.authenticateHandler,
    this.initiateQuickConnectHandler,
    this.pollQuickConnectHandler,
    this.authenticateWithQuickConnectHandler,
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

  /// Optional custom handler for [initiateQuickConnect].
  Future<ObjectResult<JellyfinQuickConnectInitiation>> Function(
    InitiateJellyfinQuickConnectRequest request,
  )?
  initiateQuickConnectHandler;

  /// Optional custom handler for [pollQuickConnect].
  Future<ObjectResult<JellyfinQuickConnectPollState>> Function(
    PollJellyfinQuickConnectRequest request,
  )?
  pollQuickConnectHandler;

  /// Optional custom handler for [authenticateWithQuickConnect].
  Future<ObjectResult<JellyfinAuthenticationResult>> Function(
    AuthenticateJellyfinQuickConnectRequest request,
  )?
  authenticateWithQuickConnectHandler;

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

  /// Recorded [initiateQuickConnect] calls.
  final List<InitiateJellyfinQuickConnectRequest> initiateQuickConnectCalls =
      <InitiateJellyfinQuickConnectRequest>[];

  /// Recorded [pollQuickConnect] calls.
  final List<PollJellyfinQuickConnectRequest> pollQuickConnectCalls =
      <PollJellyfinQuickConnectRequest>[];

  /// Recorded [authenticateWithQuickConnect] calls.
  final List<AuthenticateJellyfinQuickConnectRequest>
  authenticateWithQuickConnectCalls =
      <AuthenticateJellyfinQuickConnectRequest>[];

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
  Future<ObjectResult<JellyfinQuickConnectInitiation>> initiateQuickConnect(
    InitiateJellyfinQuickConnectRequest request,
  ) async {
    initiateQuickConnectCalls.add(request);
    if (initiateQuickConnectHandler != null) {
      return initiateQuickConnectHandler!(request);
    }
    return ObjectResult<JellyfinQuickConnectInitiation>.success(
      actionType: request.actionType,
      data: const JellyfinQuickConnectInitiation(
        code: '482915',
        secret: 'qc-fake-secret',
        isAuthenticated: false,
        serverInfo: JellyfinPublicSystemInfo(
          serverId: 'jf-server-1',
          serverName: 'Home Jellyfin',
          version: '10.10.3',
          productName: 'Jellyfin Server',
          isStartupWizardCompleted: true,
        ),
      ),
    );
  }

  @override
  Future<ObjectResult<JellyfinQuickConnectPollState>> pollQuickConnect(
    PollJellyfinQuickConnectRequest request,
  ) async {
    pollQuickConnectCalls.add(request);
    if (pollQuickConnectHandler != null) {
      return pollQuickConnectHandler!(request);
    }
    return ObjectResult<JellyfinQuickConnectPollState>.success(
      actionType: request.actionType,
      data: JellyfinQuickConnectPollState(
        code: '482915',
        secret: request.secret,
        isAuthenticated: false,
      ),
    );
  }

  @override
  Future<ObjectResult<JellyfinAuthenticationResult>>
  authenticateWithQuickConnect(
    AuthenticateJellyfinQuickConnectRequest request,
  ) async {
    authenticateWithQuickConnectCalls.add(request);
    if (authenticateWithQuickConnectHandler != null) {
      return authenticateWithQuickConnectHandler!(request);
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
          username: 'alice',
          accessToken: 'jf-qc-fake-access-token',
        ),
        serverInfo: const JellyfinPublicSystemInfo(
          serverId: 'jf-server-1',
          serverName: 'Home Jellyfin',
          version: '10.10.3',
          productName: 'Jellyfin Server',
          isStartupWizardCompleted: true,
        ),
        userProfile: const JellyfinUserProfile(
          userId: 'jf-user-1',
          username: 'alice',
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

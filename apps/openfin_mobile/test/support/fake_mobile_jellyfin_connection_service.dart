import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory test double for [JellyfinConnectionService] used by
/// `openfin_mobile` Movies and Series widget tests.
final class FakeMobileJellyfinConnectionService
    implements JellyfinConnectionService {
  /// Creates a [FakeMobileJellyfinConnectionService] with optional handlers.
  FakeMobileJellyfinConnectionService({this.validateSessionHandler});

  /// Optional custom handler for [validateSession].
  Future<ObjectResult<JellyfinSessionValidationResult>> Function(
    ValidateJellyfinSessionRequest request,
  )?
  validateSessionHandler;

  /// Count of [validateSession] invocations.
  int validateSessionCallCount = 0;

  @override
  Future<ObjectResult<JellyfinPublicSystemInfo>> probeServer(
    ProbeJellyfinServerRequest request,
  ) async {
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
    return const ObjectResult<JellyfinAuthenticationResult>.success(
      actionType: ResultActionType.authenticate,
      data: JellyfinAuthenticationResult(
        credentials: JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com',
          serverId: 'jf-server-1',
          userId: 'jf-user-1',
          deviceId: 'mobile-device-id',
          username: 'alice',
          accessToken: 'jf-mobile-token',
        ),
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
  Future<ObjectResult<JellyfinSessionValidationResult>> validateSession(
    ValidateJellyfinSessionRequest request,
  ) async {
    validateSessionCallCount++;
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
    return ActionResult.success(actionType: request.actionType);
  }
}

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('UnconfiguredJellyfinConnectionServiceTest', () {
    // Context: No concrete Jellyfin HTTP connector is wired into the active composition root.
    // Expected result: All four JellyfinConnectionService operations return a structured failure with jellyfinConnectorNotConfigured.
    test('allOperations_returnConnectorNotConfiguredFailure', () async {
      const UnconfiguredJellyfinConnectionService service =
          UnconfiguredJellyfinConnectionService();

      final ObjectResult<JellyfinPublicSystemInfo> probeResult = await service
          .probeServer(
            const ProbeJellyfinServerRequest(
              rawServerUrl: 'https://jellyfin.example.com',
            ),
          );
      final ObjectResult<JellyfinAuthenticationResult> authResult =
          await service.authenticate(
            const AuthenticateJellyfinRequest(
              rawServerUrl: 'https://jellyfin.example.com',
              username: 'alice',
              password: 'secret-password',
              deviceId: 'device-1',
            ),
          );
      final ObjectResult<JellyfinSessionValidationResult> validateResult =
          await service.validateSession(
            const ValidateJellyfinSessionRequest(
              serverUrl: 'https://jellyfin.example.com',
              accessToken: 'token-123',
              deviceId: 'device-1',
            ),
          );
      final ActionResult logoutResult = await service.logout(
        const LogoutJellyfinRequest(
          serverUrl: 'https://jellyfin.example.com',
          accessToken: 'token-123',
          deviceId: 'device-1',
        ),
      );

      for (final BaseResult result in <BaseResult>[
        probeResult,
        authResult,
        validateResult,
        logoutResult,
      ]) {
        expect(result.isFailure, isTrue);
        expect(
          result.error?.code,
          OpenfinErrorCodes.jellyfinConnectorNotConfigured,
        );
        expect(
          result.error?.localizationKey,
          OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
        );
      }
    });
  });
}

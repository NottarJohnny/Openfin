import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/requests/platform/launch_external_url_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/platform/external_url_launcher_service.dart';

/// Safe fallback implementation of [ExternalUrlLauncherService] used when no
/// host OS URL launcher adapter is configured in the composition root.
final class NoopExternalUrlLauncherService
    implements ExternalUrlLauncherService {
  /// Creates a [NoopExternalUrlLauncherService].
  const NoopExternalUrlLauncherService();

  static const OpenfinError _unsupportedError = OpenfinError(
    code: OpenfinErrorCodes.externalUrlLaunchUnsupported,
    localizationKey: OpenfinErrorLocalizationKeys.externalUrlLaunchUnsupported,
    technicalMessage:
        'No ExternalUrlLauncherService implementation is configured in the '
        'active composition root.',
  );

  @override
  Future<ActionResult> launchExternalUrl(
    LaunchExternalUrlRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _unsupportedError,
    );
  }
}

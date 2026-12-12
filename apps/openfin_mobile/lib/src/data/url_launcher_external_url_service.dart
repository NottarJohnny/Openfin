import 'package:openfin_core/openfin_core.dart';
import 'package:url_launcher/url_launcher.dart';

/// Concrete [ExternalUrlLauncherService] backed by `url_launcher`, opening
/// validated HTTPS URLs in an external OS application or web browser.
final class UrlLauncherExternalUrlService
    implements ExternalUrlLauncherService {
  /// Creates a [UrlLauncherExternalUrlService].
  const UrlLauncherExternalUrlService();

  @override
  Future<ActionResult> launchExternalUrl(
    LaunchExternalUrlRequest request,
  ) async {
    final String trimmedUrl = request.url.trim();
    final Uri? parsedUri = Uri.tryParse(trimmedUrl);
    if (trimmedUrl.isEmpty ||
        parsedUri == null ||
        parsedUri.scheme.toLowerCase() != 'https' ||
        parsedUri.host.trim().isEmpty) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.externalUrlLaunchFailed,
          localizationKey: OpenfinErrorLocalizationKeys.externalUrlLaunchFailed,
          technicalMessage: 'External URL launcher requires a valid HTTPS URI.',
        ),
      );
    }

    try {
      final bool launched = await launchUrl(
        parsedUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        return ActionResult.failure(
          actionType: request.actionType,
          error: const OpenfinError(
            code: OpenfinErrorCodes.externalUrlLaunchFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.externalUrlLaunchFailed,
            technicalMessage:
                'No external application or browser could handle the HTTPS URL.',
          ),
        );
      }
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.externalUrlLaunchFailed,
          localizationKey: OpenfinErrorLocalizationKeys.externalUrlLaunchFailed,
          technicalMessage: 'url_launcher failed to open external URL.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

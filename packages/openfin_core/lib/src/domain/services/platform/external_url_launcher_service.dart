import '../../requests/platform/launch_external_url_request.dart';
import '../../results/action_result.dart';

/// Pure-Dart platform service contract for opening external HTTPS URLs in a
/// host OS application or web browser.
abstract interface class ExternalUrlLauncherService {
  /// Launches the validated HTTPS URL contained in [request].
  ///
  /// Returns [ActionResult.failure] when the URL is invalid, no external
  /// handler can open the link, or launching fails on the host OS.
  Future<ActionResult> launchExternalUrl(LaunchExternalUrlRequest request);
}

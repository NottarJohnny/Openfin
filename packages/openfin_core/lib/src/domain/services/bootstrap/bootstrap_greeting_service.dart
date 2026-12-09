import '../../models/bootstrap/bootstrap_greeting.dart';
import '../../requests/bootstrap/get_bootstrap_greeting_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain service contract resolving localized bootstrap greeting
/// metadata for Openfin application shells.
abstract interface class BootstrapGreetingService {
  /// Resolves a [BootstrapGreeting] for the locale tag specified on [request].
  ///
  /// Returns:
  /// - `ObjectResult.success` containing a normalized [BootstrapGreeting] when
  ///   [request.localeCode] is non-blank (falling back to English when the
  ///   requested language is not yet supported).
  /// - `ObjectResult.failure` with `ResultStatus.validationError` when
  ///   [request.localeCode] is empty or whitespace-only.
  Future<ObjectResult<BootstrapGreeting>> getBootstrapGreeting(
    GetBootstrapGreetingRequest request,
  );
}

import 'package:playfin_core/playfin_core.dart';

/// Deterministic [BootstrapGreetingService] test double that always returns a
/// configured failure [ObjectResult] without throwing uncaught exceptions.
final class FailingBootstrapGreetingService
    implements BootstrapGreetingService {
  /// Creates a [FailingBootstrapGreetingService] returning [failureError] with
  /// [failureStatus].
  const FailingBootstrapGreetingService({
    required this.failureError,
    this.failureStatus = ResultStatus.failure,
  });

  /// Structured [PlayfinError] returned by [getBootstrapGreeting].
  final PlayfinError failureError;

  /// Non-success [ResultStatus] returned by [getBootstrapGreeting].
  final ResultStatus failureStatus;

  @override
  Future<ObjectResult<BootstrapGreeting>> getBootstrapGreeting(
    GetBootstrapGreetingRequest request,
  ) async {
    return ObjectResult<BootstrapGreeting>.failure(
      actionType: request.actionType,
      status: failureStatus,
      error: failureError,
    );
  }
}

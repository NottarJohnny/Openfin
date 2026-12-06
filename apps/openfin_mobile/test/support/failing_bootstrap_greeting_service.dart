import 'package:openfin_core/openfin_core.dart';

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

  /// Structured [OpenfinError] returned by [getBootstrapGreeting].
  final OpenfinError failureError;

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

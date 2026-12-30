import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/onboarding/companion_onboarding_server_event.dart';
import '../../../domain/models/onboarding/companion_onboarding_session.dart';
import '../../../domain/requests/onboarding/start_companion_onboarding_request.dart';
import '../../../domain/requests/onboarding/stop_companion_onboarding_request.dart';
import '../../../domain/requests/onboarding/update_companion_apply_progress_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/onboarding/companion_onboarding_server_service.dart';

/// Safe fallback implementation of [CompanionOnboardingServerService] used on
/// browser-only targets (Web) and isolated widget test harnesses where local
/// LAN socket binding is unavailable.
final class UnsupportedCompanionOnboardingServerService
    implements CompanionOnboardingServerService {
  /// Creates an [UnsupportedCompanionOnboardingServerService].
  const UnsupportedCompanionOnboardingServerService();

  static const OpenfinError _unsupportedError = OpenfinError(
    code: OpenfinErrorCodes.companionOnboardingUnsupported,
    localizationKey:
        OpenfinErrorLocalizationKeys.companionOnboardingUnsupported,
    technicalMessage:
        'Phone Companion LAN onboarding HTTP server is not supported on the '
        'active platform.',
  );

  @override
  bool get isSupported => false;

  @override
  CompanionOnboardingSession? get activeSession => null;

  @override
  Stream<CompanionOnboardingServerEvent> get events =>
      const Stream<CompanionOnboardingServerEvent>.empty();

  @override
  Future<ObjectResult<CompanionOnboardingSession>> startSession(
    StartCompanionOnboardingRequest request,
  ) async {
    return ObjectResult<CompanionOnboardingSession>.failure(
      actionType: request.actionType,
      error: _unsupportedError,
    );
  }

  @override
  Future<ActionResult> updateApplyProgress(
    UpdateCompanionApplyProgressRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _unsupportedError,
    );
  }

  @override
  Future<ActionResult> stopSession(
    StopCompanionOnboardingRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }
}

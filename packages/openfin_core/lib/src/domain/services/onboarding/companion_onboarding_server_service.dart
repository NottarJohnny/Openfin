import '../../models/onboarding/companion_onboarding_server_event.dart';
import '../../models/onboarding/companion_onboarding_session.dart';
import '../../requests/onboarding/start_companion_onboarding_request.dart';
import '../../requests/onboarding/stop_companion_onboarding_request.dart';
import '../../requests/onboarding/update_companion_apply_progress_request.dart';
import '../../results/action_result.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain contract governing the ephemeral Phone Companion LAN
/// onboarding HTTP listener (`ADR-0017`).
///
/// Native implementations bind strictly to an active private RFC 1918 LAN IPv4
/// address on an OS-assigned ephemeral port, enforce a single-use 256-bit
/// CSPRNG token and 5-minute TTL (no PIN), serve a self-contained EN/FR HTML
/// portal with zero external network dependencies, and tear down immediately
/// upon completion delivery, user exit, feature-flag disable, or app
/// backgrounding.
abstract interface class CompanionOnboardingServerService {
  /// Returns `true` on native platforms capable of binding local LAN sockets
  /// and `false` on browser-only targets such as Web.
  bool get isSupported;

  /// Currently active pairing session metadata, or `null` when stopped.
  CompanionOnboardingSession? get activeSession;

  /// Broadcast stream of server lifecycle and validated payload submission
  /// events.
  Stream<CompanionOnboardingServerEvent> get events;

  /// Starts a fresh ephemeral LAN pairing session after stopping any stale
  /// prior session.
  ///
  /// Fails with `ResultStatus.offline` (`companionOnboardingNoLocalNetwork`)
  /// if no private RFC 1918 Wi-Fi/Ethernet IPv4 interface is available, or
  /// `ResultStatus.failure` (`companionOnboardingUnsupported`) on Web.
  Future<ObjectResult<CompanionOnboardingSession>> startSession(
    StartCompanionOnboardingRequest request,
  );

  /// Updates the live secret-free progress snapshot served by
  /// `GET /pair/<TOKEN>/status`.
  Future<ActionResult> updateApplyProgress(
    UpdateCompanionApplyProgressRequest request,
  );

  /// Idempotently closes the HTTP listener, revokes the 256-bit token, cancels
  /// timers, and clears all in-memory state.
  Future<ActionResult> stopSession(StopCompanionOnboardingRequest request);
}

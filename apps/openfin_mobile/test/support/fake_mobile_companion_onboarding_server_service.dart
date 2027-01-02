import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [CompanionOnboardingServerService] test double for
/// `apps/openfin_mobile` bootstrap and lifecycle tests.
final class FakeMobileCompanionOnboardingServerService
    implements CompanionOnboardingServerService {
  /// Canonical 64-hex synthetic pairing token for mobile shell tests.
  static const String sampleToken =
      '2222222222222222222222222222222222222222222222222222222222222222';

  final StreamController<CompanionOnboardingServerEvent> _eventsController =
      StreamController<CompanionOnboardingServerEvent>.broadcast();

  /// Recorded [stopSession] invocations.
  final List<StopCompanionOnboardingRequest> stopRequests =
      <StopCompanionOnboardingRequest>[];

  CompanionOnboardingSession? _activeSession;

  @override
  bool get isSupported => true;

  @override
  CompanionOnboardingSession? get activeSession => _activeSession;

  @override
  Stream<CompanionOnboardingServerEvent> get events => _eventsController.stream;

  @override
  Future<ObjectResult<CompanionOnboardingSession>> startSession(
    StartCompanionOnboardingRequest request,
  ) async {
    final CompanionOnboardingSession session = CompanionOnboardingSession(
      sessionId: 'mobile-companion-session-1',
      lanIpv4Address: '192.168.1.50',
      port: 54322,
      pairingUrl: 'http://192.168.1.50:54322/pair/$sampleToken',
      expiresAtUtc: DateTime.now().toUtc().add(request.sessionTtl),
    );
    _activeSession = session;
    return ObjectResult<CompanionOnboardingSession>.success(
      actionType: request.actionType,
      data: session,
    );
  }

  @override
  Future<ActionResult> updateApplyProgress(
    UpdateCompanionApplyProgressRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> stopSession(
    StopCompanionOnboardingRequest request,
  ) async {
    stopRequests.add(request);
    final String? stoppedId = _activeSession?.sessionId;
    _activeSession = null;
    if (stoppedId != null && !_eventsController.isClosed) {
      _eventsController.add(
        CompanionServerStoppedEvent(
          sessionId: stoppedId,
          reason: request.reason,
        ),
      );
    }
    return ActionResult.success(actionType: request.actionType);
  }

  /// Releases the internal event stream cleanly.
  Future<void> dispose() async {
    await _eventsController.close();
  }
}

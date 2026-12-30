import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [CompanionOnboardingServerService] test double for
/// `feature_settings` notifier and widget tests.
final class FakeCompanionOnboardingServerService
    implements CompanionOnboardingServerService {
  /// Creates a [FakeCompanionOnboardingServerService].
  FakeCompanionOnboardingServerService({
    this.isSupported = true,
    this.startFailureError,
    this.startFailureStatus = ResultStatus.offline,
  });

  /// Canonical 64-hex test pairing token (synthetic, non-sensitive).
  static const String samplePairingToken =
      'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

  final StreamController<CompanionOnboardingServerEvent> _eventsController =
      StreamController<CompanionOnboardingServerEvent>.broadcast();

  /// Optional injected failure returned by [startSession].
  OpenfinError? startFailureError;

  /// Result status paired with [startFailureError].
  ResultStatus startFailureStatus;

  /// Recorded [startSession] calls.
  final List<StartCompanionOnboardingRequest> startRequests =
      <StartCompanionOnboardingRequest>[];

  /// Recorded [updateApplyProgress] calls.
  final List<UpdateCompanionApplyProgressRequest> progressUpdates =
      <UpdateCompanionApplyProgressRequest>[];

  /// Recorded [stopSession] calls.
  final List<StopCompanionOnboardingRequest> stopRequests =
      <StopCompanionOnboardingRequest>[];

  CompanionOnboardingSession? _activeSession;
  int _sessionCounter = 0;

  @override
  final bool isSupported;

  @override
  CompanionOnboardingSession? get activeSession => _activeSession;

  @override
  Stream<CompanionOnboardingServerEvent> get events => _eventsController.stream;

  @override
  Future<ObjectResult<CompanionOnboardingSession>> startSession(
    StartCompanionOnboardingRequest request,
  ) async {
    startRequests.add(request);
    final OpenfinError? failure = startFailureError;
    if (failure != null) {
      return ObjectResult<CompanionOnboardingSession>.failure(
        actionType: request.actionType,
        status: startFailureStatus,
        error: failure,
      );
    }

    _sessionCounter++;
    final String sessionId = 'fake-companion-session-$_sessionCounter';
    final CompanionOnboardingSession session = CompanionOnboardingSession(
      sessionId: sessionId,
      lanIpv4Address: '192.168.1.42',
      port: 54320 + _sessionCounter,
      pairingUrl:
          'http://192.168.1.42:${54320 + _sessionCounter}/pair/$samplePairingToken',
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
    progressUpdates.add(request);
    if (request.progressSnapshot.phase == CompanionApplyPhase.completed) {
      _activeSession = null;
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> stopSession(
    StopCompanionOnboardingRequest request,
  ) async {
    stopRequests.add(request);
    final String? stoppedId = _activeSession?.sessionId;
    _activeSession = null;
    if (stoppedId != null) {
      emitEvent(
        CompanionServerStoppedEvent(
          sessionId: stoppedId,
          reason: request.reason,
        ),
      );
    }
    return ActionResult.success(actionType: request.actionType);
  }

  /// Emits a synthetic [CompanionOnboardingServerEvent] to active listeners.
  void emitEvent(CompanionOnboardingServerEvent event) {
    if (!_eventsController.isClosed) {
      _eventsController.add(event);
    }
  }

  /// Closes the internal event stream cleanly.
  Future<void> dispose() async {
    await _eventsController.close();
  }
}

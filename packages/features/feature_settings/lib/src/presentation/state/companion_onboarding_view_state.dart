import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

import 'companion_onboarding_phase.dart';

/// Immutable UI presentation state exposed by `companionOnboardingProvider`.
///
/// Never holds raw submitted passwords or WireGuard `.conf` secrets.
@immutable
final class CompanionOnboardingViewState {
  /// Creates a [CompanionOnboardingViewState].
  CompanionOnboardingViewState({
    this.phase = CompanionOnboardingPhase.idle,
    this.session,
    this.remainingSeconds = 0,
    Iterable<CompanionApplyStepSnapshot> steps =
        const <CompanionApplyStepSnapshot>[],
    this.hasStagedJellyfinForQuickConnect = false,
    this.lastError,
  }) : steps = List<CompanionApplyStepSnapshot>.unmodifiable(steps);

  /// Current pairing and automated apply lifecycle phase.
  final CompanionOnboardingPhase phase;

  /// Active ephemeral LAN session metadata while pairing, or `null` when idle.
  final CompanionOnboardingSession? session;

  /// Remaining seconds before the hard 5-minute pairing TTL expires.
  final int remainingSeconds;

  /// Ordered live progress snapshots for each submitted service step.
  final List<CompanionApplyStepSnapshot> steps;

  /// Whether Jellyfin URL(s) were staged without credentials so the TV UI can
  /// present a primary auto-focused **Sign in with Quick Connect** action.
  final bool hasStagedJellyfinForQuickConnect;

  /// Structured diagnostic error when [phase] is
  /// [CompanionOnboardingPhase.error], [CompanionOnboardingPhase.expired], or
  /// [CompanionOnboardingPhase.networkChanged].
  final OpenfinError? lastError;

  /// Returns `true` when at least one apply step ended in `failed` or `skipped`.
  bool get hasPartialFailures => steps.any(
    (CompanionApplyStepSnapshot step) =>
        step.status == CompanionApplyStepStatus.failed ||
        step.status == CompanionApplyStepStatus.skipped,
  );

  /// Returns a copy of this view state with updated fields.
  CompanionOnboardingViewState copyWith({
    CompanionOnboardingPhase? phase,
    CompanionOnboardingSession? session,
    bool clearSession = false,
    int? remainingSeconds,
    Iterable<CompanionApplyStepSnapshot>? steps,
    bool? hasStagedJellyfinForQuickConnect,
    OpenfinError? lastError,
    bool clearError = false,
  }) {
    return CompanionOnboardingViewState(
      phase: phase ?? this.phase,
      session: clearSession ? null : (session ?? this.session),
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      steps: steps ?? this.steps,
      hasStagedJellyfinForQuickConnect:
          hasStagedJellyfinForQuickConnect ??
          this.hasStagedJellyfinForQuickConnect,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! CompanionOnboardingViewState ||
        other.phase != phase ||
        other.session != session ||
        other.remainingSeconds != remainingSeconds ||
        other.hasStagedJellyfinForQuickConnect !=
            hasStagedJellyfinForQuickConnect ||
        other.lastError != lastError ||
        other.steps.length != steps.length) {
      return false;
    }
    for (int index = 0; index < steps.length; index++) {
      if (other.steps[index] != steps[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    phase,
    session,
    remainingSeconds,
    Object.hashAll(steps),
    hasStagedJellyfinForQuickConnect,
    lastError,
  );
}

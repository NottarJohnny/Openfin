import 'package:meta/meta.dart';

import 'companion_submitted_payload.dart';

/// Concise sealed hierarchy of lifecycle events emitted by
/// `CompanionOnboardingServerService`.
@immutable
sealed class CompanionOnboardingServerEvent {
  /// Creates a [CompanionOnboardingServerEvent] correlated to [sessionId].
  const CompanionOnboardingServerEvent({required this.sessionId});

  /// Identifier of the companion pairing session that emitted this event.
  final String sessionId;
}

/// Emitted once when the companion phone submits a validated, single-use
/// configuration payload (`POST /pair/<TOKEN>/submit` returned `202`).
@immutable
final class CompanionPayloadSubmittedEvent
    extends CompanionOnboardingServerEvent {
  /// Creates a [CompanionPayloadSubmittedEvent].
  const CompanionPayloadSubmittedEvent({
    required super.sessionId,
    required this.payload,
  });

  /// Normalized, validated onboarding payload ready for automated Apply &
  /// Connect orchestration.
  final CompanionSubmittedPayload payload;
}

/// Emitted when the pairing session exceeds its hard TTL timeout without
/// completing onboarding.
@immutable
final class CompanionSessionExpiredEvent
    extends CompanionOnboardingServerEvent {
  /// Creates a [CompanionSessionExpiredEvent].
  const CompanionSessionExpiredEvent({required super.sessionId});
}

/// Emitted when the pairing session hits its bounded invalid submission attempt
/// limit and immediately revokes the token and shuts down.
@immutable
final class CompanionAttemptLimitExceededEvent
    extends CompanionOnboardingServerEvent {
  /// Creates a [CompanionAttemptLimitExceededEvent].
  const CompanionAttemptLimitExceededEvent({required super.sessionId});
}

/// Emitted whenever the ephemeral LAN HTTP server shuts down cleanly (after
/// completion delivery, manual cancel, backgrounding, or flag disable).
@immutable
final class CompanionServerStoppedEvent extends CompanionOnboardingServerEvent {
  /// Creates a [CompanionServerStoppedEvent].
  const CompanionServerStoppedEvent({
    required super.sessionId,
    required this.reason,
  });

  /// Non-sensitive machine reason describing why the listener closed.
  final String reason;
}

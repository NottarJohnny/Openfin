import 'package:meta/meta.dart';

import 'companion_apply_phase.dart';
import 'companion_apply_step_snapshot.dart';

/// Secret-free aggregate progress payload mirrored simultaneously to the TV UI
/// and `GET /pair/<TOKEN>/status` JSON responses.
@immutable
final class CompanionApplyProgressSnapshot {
  /// Creates a [CompanionApplyProgressSnapshot].
  CompanionApplyProgressSnapshot({
    required this.phase,
    Iterable<CompanionApplyStepSnapshot> steps =
        const <CompanionApplyStepSnapshot>[],
    this.hasStagedJellyfinForQuickConnect = false,
  }) : steps = List<CompanionApplyStepSnapshot>.unmodifiable(steps);

  /// Overall apply lifecycle phase.
  final CompanionApplyPhase phase;

  /// Ordered per-service progress snapshots.
  final List<CompanionApplyStepSnapshot> steps;

  /// Whether Jellyfin URL(s) were staged without credentials so the TV UI can
  /// highlight **Sign in with Quick Connect** immediately upon completion.
  final bool hasStagedJellyfinForQuickConnect;

  /// Serializes this secret-free snapshot into a JSON-compatible map for
  /// `GET /pair/<TOKEN>/status`.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'phase': phase.wireValue,
      'hasStagedJellyfinForQuickConnect': hasStagedJellyfinForQuickConnect,
      'steps': steps
          .map((CompanionApplyStepSnapshot step) => step.toJson())
          .toList(growable: false),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! CompanionApplyProgressSnapshot ||
        other.phase != phase ||
        other.hasStagedJellyfinForQuickConnect !=
            hasStagedJellyfinForQuickConnect ||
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
    hasStagedJellyfinForQuickConnect,
    Object.hashAll(steps),
  );

  @override
  String toString() {
    return 'CompanionApplyProgressSnapshot('
        'phase: $phase, '
        'hasStagedJellyfinForQuickConnect: $hasStagedJellyfinForQuickConnect, '
        'steps: $steps'
        ')';
  }
}

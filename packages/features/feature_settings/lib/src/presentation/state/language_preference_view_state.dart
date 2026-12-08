import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable Riverpod presentation state exposing the active
/// [OpenfinLanguagePreference], optional non-blocking [lastError], and
/// [isUpdating] status.
@immutable
final class LanguagePreferenceViewState {
  /// Creates a [LanguagePreferenceViewState].
  const LanguagePreferenceViewState({
    required this.preference,
    this.lastError,
    this.isUpdating = false,
  });

  /// Active language preference (`system`, `english`, or `french`).
  final OpenfinLanguagePreference preference;

  /// Optional structured error surfaced on storage corruption or write failure.
  final OpenfinError? lastError;

  /// Whether a language persistence update is currently in progress.
  final bool isUpdating;

  /// Returns a copy of this view state with updated fields.
  LanguagePreferenceViewState copyWith({
    OpenfinLanguagePreference? preference,
    OpenfinError? lastError,
    bool clearError = false,
    bool? isUpdating,
  }) {
    return LanguagePreferenceViewState(
      preference: preference ?? this.preference,
      lastError: clearError ? null : (lastError ?? this.lastError),
      isUpdating: isUpdating ?? this.isUpdating,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LanguagePreferenceViewState &&
        other.preference == preference &&
        other.lastError == lastError &&
        other.isUpdating == isUpdating;
  }

  @override
  int get hashCode => Object.hash(preference, lastError, isUpdating);
}

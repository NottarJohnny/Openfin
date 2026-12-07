import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable Riverpod presentation state combining the active
/// [OpenfinThemePreferences], an optional non-blocking [lastError], and an
/// [isUpdating] transition flag.
@immutable
final class ThemePreferencesViewState {
  /// Creates a [ThemePreferencesViewState].
  const ThemePreferencesViewState({
    required this.preferences,
    this.lastError,
    this.isUpdating = false,
  });

  /// Active, validated appearance preferences driving the root `MaterialApp`.
  final OpenfinThemePreferences preferences;

  /// Optional structured error surfaced when the most recent update failed
  /// validation or execution.
  final OpenfinError? lastError;

  /// Indicates whether a theme preference mutation is currently in progress.
  final bool isUpdating;

  /// Returns a copy of this view state with updated fields.
  ///
  /// Pass `clearError: true` to explicitly clear [lastError] back to `null`.
  ThemePreferencesViewState copyWith({
    OpenfinThemePreferences? preferences,
    OpenfinError? lastError,
    bool clearError = false,
    bool? isUpdating,
  }) {
    return ThemePreferencesViewState(
      preferences: preferences ?? this.preferences,
      lastError: clearError ? null : (lastError ?? this.lastError),
      isUpdating: isUpdating ?? this.isUpdating,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ThemePreferencesViewState &&
        other.preferences == preferences &&
        other.lastError == lastError &&
        other.isUpdating == isUpdating;
  }

  @override
  int get hashCode => Object.hash(preferences, lastError, isUpdating);

  @override
  String toString() {
    return 'ThemePreferencesViewState('
        'preferences: $preferences, '
        'lastError: $lastError, '
        'isUpdating: $isUpdating'
        ')';
  }
}
